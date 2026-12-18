-- バトルの演出（試作の dmgNum・fxImpact・fxBlast・fxBeam・fxCharge・skillName・cutIn を移したもの）
-- 位置はワールドのピクセル（Map の中）。試作の CSS ピクセルは U=1.5 で割ってワールドに直す
-- 動きは試作と同じく「コマ送り（steps）」にして、ドット絵らしく見せる
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)

local Fx = {}

local U = 1.5
local FXC = {
	Fire = { "#fff8c0", "#ffd84a", "#ff9a2a", "#ff5a2a", "#c8281a", "#5a1008" },
	Water = { "#ffffff", "#c8f0ff", "#7ad0ff", "#3da5ff", "#1a6ad8", "#0a2a60" },
	Grass = { "#f0ffd0", "#b8f070", "#7ad84a", "#4aa83a", "#2a7a2a", "#0e3010" },
	Light = { "#ffffff", "#fffbd0", "#fff070", "#ffd84a", "#e8a820", "#5a3a08" },
	Dark = { "#f0e0ff", "#c89aff", "#a65cff", "#6a2ac8", "#3a1470", "#12061e" },
}
local C3 = {}
for k, v in FXC do
	C3[k] = {}
	for i, h in v do
		C3[k][i] = Color3.fromHex(h)
	end
end
Fx.C = C3
-- 数字の見た目（試作の DST の P＝1ドットの大きさ）
local DP = { n = 3, crit = 4, big = 5, heal = 3, hurt = 3 }
-- 奥義のカットインの長さ（秒）
local CI_DUR = { Common = 1.4, Rare = 1.4, Epic = 1.5, Legendary = 1.75, Mythic = 1.95, Ultra = 2.4 }
local RORD = { Common = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Ultra = 5 }

local layer: Frame = nil -- ワールドの上（Map の中）
local screen: Frame = nil -- 画面全体
local anims = {}

function Fx.init(worldLayer: Frame, screenLayer: Frame)
	layer = worldLayer
	screen = screenLayer
end

-- t 秒ごとに fn(経過秒) を呼ぶ。dur を過ぎたら obj を消す
local function run(dur: number, obj: Instance?, fn: (number) -> ())
	table.insert(anims, { t = 0, dur = dur, obj = obj, fn = fn })
end

function Fx.update(dt: number)
	for i = #anims, 1, -1 do
		local a = anims[i]
		a.t += dt
		local ok = pcall(a.fn, math.min(a.t, a.dur))
		if not ok or a.t >= a.dur then
			if a.obj then
				a.obj:Destroy()
			end
			table.remove(anims, i)
		end
	end
end

function Fx.clear()
	for _, a in anims do
		if a.obj then
			a.obj:Destroy()
		end
	end
	anims = {}
end

-- コマ送り：0..1 を n 段に
local function steps(p: number, n: number): number
	return math.min(1, math.floor(p * n + 1e-6) / n)
end
-- キーフレーム：{ {位置, 値}, ... } を直線でつなぐ
local function kf(p: number, k): number
	if p <= k[1][1] then
		return k[1][2]
	end
	for i = 2, #k do
		if p <= k[i][1] then
			local a, b = k[i - 1], k[i]
			local f = if b[1] > a[1] then (p - a[1]) / (b[1] - a[1]) else 1
			return a[2] + (b[2] - a[2]) * f
		end
	end
	return k[#k][2]
end
Fx.kf = kf

local function img(name: string, parent: Instance, w: number, h: number, z: number?): ImageLabel
	local l = Sprite.new(name)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = UDim2.fromOffset(w, h)
	l.ZIndex = z or 6
	l.Parent = parent
	return l
end

local function scaleOf(o: Instance): UIScale
	local s = Instance.new("UIScale")
	s.Parent = o
	return s
end

--------------------------------------------------------------------------------
-- ダメージの数字（メイプルストーリー風）：1けたずつ上から落ちてきて、少し止まってから上へ消える
local live = {}
-- adv＝属性が有利（数字の下に「効果ばつぐん！」。同じ敵に重なっているときは1つ目だけ）
function Fx.dmg(x: number, y: number, val: number, st: string?, adv: boolean?)
	st = st or "n"
	local P = DP[st] or 3
	local txt = (if st == "heal" then "+" else "") .. tostring(math.max(0, math.floor(val + 0.5)))
	local n = #txt
	local step, gw, gh = 7 * P / U, 9 * P / U, 11 * P / U
	local W, H = (n * 7 * P + 2 * P) / U, gh
	-- 同じ相手に出ている数字の分だけ上に積む
	local lvl = 0
	local tnow = os.clock()
	for i = #live, 1, -1 do
		local d = live[i]
		if tnow - d.t > 0.62 then
			table.remove(live, i)
		elseif math.abs(d.x - x) < 24 and math.abs(d.y - y) < 24 then
			lvl += 1
		end
	end
	table.insert(live, { x = x, y = y, t = tnow })
	local cy = y - H / 2 - lvl * (H - P / U)
	local box = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, cy), Size = UDim2.fromOffset(W, H), ZIndex = 8, Parent = layer })
	local bs = scaleOf(box)
	local glyphs = {}
	for i = 1, n do
		local ch = txt:sub(i, i)
		local g = img("Fx/dg_" .. st .. "_" .. (if ch == "+" then "plus" else ch), box, gw, gh, 10)
		g.Position = UDim2.fromOffset((i - 1) * step + gw / 2, gh / 2)
		g.ImageTransparency = 1
		glyphs[i] = { g = g, s = scaleOf(g) }
	end
	local special = st == "crit" or st == "big"
	local star, ss, lab
	if special then
		local r = if st == "big" then math.min(90, math.max(W * U * 0.42, 56)) else math.min(70, math.max(W * U * 0.42, 36))
		local sz = (r * 2 + 4) / U
		star = img("Fx/star_" .. st, box, sz, sz, 9)
		star.Position = UDim2.fromScale(0.5, 0.5)
		ss = scaleOf(star)
		lab = UI.text({ Text = if st == "big" then "奥義!!" else "CRITICAL!", TextSize = if st == "big" then 11 else 9, TextColor3 = if st == "big" then Color3.fromHex("#ffe066") else Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -1), Size = UDim2.fromOffset(80, 12), ZIndex = 11, Parent = box })
		local ls = lab:FindFirstChildOfClass("UIStroke")
		if ls then
			ls.Color = if st == "big" then Color3.fromHex("#1a0a28") else Color3.fromHex("#a8102e")
			ls.Thickness = 2
		end
	end
	local advLab
	if adv and lvl == 0 then
		advLab = UI.text({ Text = "効果ばつぐん！", TextSize = 9, TextColor3 = Color3.fromRGB(255, 200, 60), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.fromOffset(80, 11), ZIndex = 11, Parent = box })
		local ls = advLab:FindFirstChildOfClass("UIStroke")
		if ls then
			ls.Color = Color3.fromRGB(120, 30, 0)
			ls.Thickness = 2
		end
	end
	local hold = if st == "big" then 0.9 elseif st == "crit" then 0.62 else 0.43
	local dur = hold + 0.38 + n * 0.038
	local rise = (if st == "n" then 26 else 34) / U
	local sdur = if st == "big" then 0.9 else 0.62
	run(dur, box, function(t)
		local p = steps(t / dur, 14)
		local hp = hold / dur
		bs.Scale = if special then kf(p, { { 0, 1.5 }, { 0.12, 1 } }) else 1
		local fade = if p > hp then (p - hp) / (1 - hp) else 0
		box.Position = UDim2.fromOffset(x, cy - rise * fade)
		for i, g in glyphs do
			local q = steps(math.clamp((t - (i - 1) * 0.038) / 0.15, 0, 1), 5)
			local started = t >= (i - 1) * 0.038
			g.s.Scale = kf(q, { { 0, 1.7 }, { 0.6, 0.9 }, { 1, 1 } })
			g.g.Position = UDim2.fromOffset((i - 1) * step + gw / 2, gh / 2 - kf(q, { { 0, 4 * P / U }, { 0.6, 0 } }))
			g.g.ImageTransparency = if not started then 1 else math.max(kf(q, { { 0, 1 }, { 0.6, 0 } }), fade)
		end
		if advLab then
			advLab.TextTransparency = fade
			local als = advLab:FindFirstChildOfClass("UIStroke")
			if als then
				als.Transparency = fade
			end
		end
		if star then
			local q = steps(math.min(t / sdur, 1), 10)
			ss.Scale = kf(q, { { 0, 0.2 }, { 0.25, 1.15 }, { 0.6, 1 }, { 1, 1.3 } })
			star.Rotation = kf(q, { { 0, 0 }, { 0.25, 20 }, { 0.6, 30 }, { 1, 45 } })
			star.ImageTransparency = kf(q, { { 0, 0 }, { 0.25, 0 }, { 0.6, 0.1 }, { 1, 1 } })
			lab.TextTransparency = fade
			local ls = lab:FindFirstChildOfClass("UIStroke")
			if ls then
				ls.Transparency = fade
			end
		end
	end)
end

--------------------------------------------------------------------------------
-- 輪（地面に広がる楕円）
function Fx.ring(x: number, y: number, r: number, col: Color3, th: number?)
	local c = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(r * 2, r * 1.3), ZIndex = 5, Parent = layer })
	UI.corner(c, 999)
	local st = UI.stroke(c, col, th or 3, 0)
	local s = scaleOf(c)
	run(0.5, c, function(t)
		local p = steps(t / 0.5, 10)
		s.Scale = 0.1 + 0.9 * p
		st.Transparency = p
	end)
end

-- 属性の形の粒が飛び散る（炎・しずく・葉・きらめき・けむり）
function Fx.parts(x: number, y: number, el: string?, n: number?, pw: number?, up: number?)
	n = n or 10
	pw = pw or 60
	up = up or 0
	local hasEl = el and C3[el]
	for i = 1, n :: number do
		local sz = if i % 3 == 0 then 7 * 1.4 else 7
		local o: GuiObject
		if hasEl then
			o = img("Fx/pt_" .. el, layer, sz, sz, 7)
		else
			local s = 2 + math.random(0, 2)
			o = UI.frame({ BackgroundColor3 = if i % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromHex("#ffe680"), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s), ZIndex = 7, Parent = layer })
		end
		o.Position = UDim2.fromOffset(x, y)
		local sc = scaleOf(o)
		local a = math.random() * math.pi * 2
		local r = (0.4 + math.random()) * pw
		local dx, dy = math.cos(a) * r, math.sin(a) * r * 0.7 - up
		local fall = if el == "Fire" or el == "Light" then -12 else 14
		local rot = (math.random() * 2 - 1) * 360
		local dur = 0.45 + math.random() * 0.35
		run(dur, o, function(t)
			local p = steps(t / dur, 9)
			local m = math.min(p / 0.7, 1)
			local f = if p > 0.7 then (p - 0.7) / 0.3 else 0
			o.Position = UDim2.fromOffset(math.floor(x + dx * m), math.floor(y + dy * m + fall * f))
			sc.Scale = kf(p, { { 0, 1 }, { 0.7, 0.6 }, { 1, 0.3 } })
			o.Rotation = rot * kf(p, { { 0, 0 }, { 0.7, 1 }, { 1, 1.3 } })
			local tr = kf(p, { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } })
			if o:IsA("ImageLabel") then
				o.ImageTransparency = tr
			else
				o.BackgroundTransparency = tr
			end
		end)
	end
end

-- 当たったときの光（属性の色の十字の閃光）
function Fx.flash(x: number, y: number, el: string?, r: number?)
	r = r or 18
	local o = img("Fx/fl_" .. (if el and C3[el] then el else "Light"), layer, r * 2, r * 2, 7)
	o.Position = UDim2.fromOffset(x, y)
	local s = scaleOf(o)
	run(0.28, o, function(t)
		local p = steps(t / 0.28, 6)
		s.Scale = kf(p, { { 0, 0.3 }, { 0.35, 1 }, { 1, 1.25 } })
		o.Rotation = kf(p, { { 0, 0 }, { 0.35, 20 }, { 1, 30 } })
		o.ImageTransparency = kf(p, { { 0, 0 }, { 0.35, 0 }, { 1, 1 } })
	end)
end

function Fx.impact(x: number, y: number, el: string?, big: boolean?)
	Fx.flash(x, y, el, if big then 26 else 14)
	Fx.parts(x, y, el, if big then 12 else 4, if big then 70 else 34, if big then 20 else 8)
end

-- 爆発（範囲の技）
function Fx.blast(x: number, y: number, el: string?, r: number)
	local C = C3[el or ""] or C3.Light
	Fx.ring(x, y, r * 0.6, C[1])
	task.delay(0.09, function()
		Fx.ring(x, y, r, C[3])
	end)
	Fx.flash(x, y, el, r * 0.55)
	Fx.boom(x, y, math.max(18, r * 0.45), el)
	Fx.parts(x, y, el, 18, r * 1.1, 24)
end

-- ビーム（直線の技）
function Fx.beam(x: number, y: number, dx: number, dy: number, len: number, el: string?)
	local C = C3[el or ""] or C3.Light
	local b = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + dx * len / 2, y + dy * len / 2), Size = UDim2.fromOffset(len, 2), Rotation = math.deg(math.atan2(dy, dx)), ZIndex = 6, Parent = layer })
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C[5]),
		ColorSequenceKeypoint.new(0.25, C[3]),
		ColorSequenceKeypoint.new(0.45, C[1]),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.55, C[1]),
		ColorSequenceKeypoint.new(0.75, C[3]),
		ColorSequenceKeypoint.new(1, C[5]),
	})
	g.Parent = b
	run(0.42, b, function(t)
		local p = steps(t / 0.42, 7)
		b.Size = UDim2.fromOffset(len, kf(p, { { 0, 1.5 }, { 0.25, 14 }, { 0.6, 10 }, { 1, 0 } }))
		b.BackgroundTransparency = kf(p, { { 0, 0 }, { 0.6, 0 }, { 1, 1 } })
	end)
	for i = 1, 8 do
		task.delay(i * 0.025, function()
			Fx.parts(x + dx * i * 36, y + dy * i * 36, el, 2, 22, 6)
		end)
	end
end

-- 力をためる：足元から属性の粒が立ちのぼり、モンスターが光る
function Fx.charge(x: number, y: number, el: string?, target: ImageLabel?)
	local C = C3[el or ""] or C3.Light
	Fx.sheet("charge", x, y + 6, math.max(70, (if target then target.Size.Y.Offset else 40) * 1.7), 0.52, { g = true })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		task.delay(i * 0.02, function()
			local o = img("Fx/pt_" .. (if C3[el or ""] then el else "Light"), layer, 7, 7, 7)
			local px, py = x + math.cos(a) * 22, y - 4 + math.sin(a) * 8
			o.Position = UDim2.fromOffset(px, py)
			run(0.42, o, function(t)
				local p = steps(t / 0.42, 7)
				o.Position = UDim2.fromOffset(px, py - 36 * p)
				o.ImageTransparency = p
			end)
		end)
	end
	-- 光る：同じ絵を白っぽく重ねて点滅させる
	if target and target.Parent then
		local gl = target:Clone()
		for _, ch in gl:GetChildren() do
			ch:Destroy()
		end
		gl.Position = UDim2.fromScale(0.5, 0.5)
		gl.AnchorPoint = Vector2.new(0.5, 0.5)
		gl.Size = UDim2.fromScale(1, 1)
		gl.ImageColor3 = C[2]
		gl.ImageTransparency = 1
		gl.ZIndex = target.ZIndex + 1
		gl.Parent = target
		run(0.36, gl, function(t)
			local p = steps(t / 0.36, 6)
			gl.ImageTransparency = kf(p, { { 0, 1 }, { 0.4, 0.35 }, { 1, 1 } })
		end)
	end
end

-- 技の名前：属性の色の「技」の札＋ふちの太い文字。横から滑り込む
function Fx.skillName(x: number, y: number, name: string, el: string?, kind: string?)
	local C = C3[el or ""] or C3.Light
	local box = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 12, Parent = layer })
	UI.hlist(box, 0)
	local tag = UI.text({ Text = kind or "技", TextSize = 9, TextColor3 = C[6], Size = UDim2.fromOffset(0, 13), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = 1, ZIndex = 13, Parent = box })
	UI.grad(tag, C[2], C[4], 90)
	UI.pad(tag, 4, 0)
	-- UIStroke は1つしか効かないので、文字のふちを枠に変えて使う
	local tst = tag:FindFirstChildOfClass("UIStroke") or UI.stroke(tag)
	tst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tst.Color = C[6]
	tst.Thickness = 1.5
	tst.Transparency = 0
	-- 名前の後ろの帯（右へ行くほど透ける）。UIGradient は文字にもかかるので、帯は別の枠にする
	local nb = UI.frame({ BackgroundColor3 = C[6], Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 12, Parent = box })
	local ng = Instance.new("UIGradient")
	ng.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1) })
	ng.Parent = nb
	local nm = UI.text({ Text = name, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 13, Parent = nb })
	UI.pad(nm, 8, 0, 14, 0)
	local ns = nm:FindFirstChildOfClass("UIStroke")
	if ns then
		ns.Color = C[6]
		ns.Thickness = 1.5
	end
	local parts = { { tag, "TextTransparency", 0 }, { tag, "BackgroundTransparency", 0 }, { tst, "Transparency", 0 }, { nm, "TextTransparency", 0 }, { nb, "BackgroundTransparency", 0 } }
	if ns then
		table.insert(parts, { ns, "Transparency", 0 })
	end
	run(1.2, box, function(t)
		local p = steps(t / 1.2, 16)
		local ox = kf(p, { { 0, -22 }, { 0.15, 1 }, { 0.75, 0 } })
		local oy = kf(p, { { 0, 0 }, { 0.75, 0 }, { 1, -11 } })
		box.Position = UDim2.fromOffset(x + ox, y + oy)
		local a = kf(p, { { 0, 1 }, { 0.15, 0 }, { 0.75, 0 }, { 1, 1 } })
		for _, q in parts do
			q[1][q[2]] = math.max(q[3], a)
		end
	end)
end

--------------------------------------------------------------------------------
-- 奥義のカットイン（自分のモンスターのとき）。画面の 960×540 の枠に試作と同じ位置で組む
-- o = { rar, el, tag, sub, name, mon, shiny }
function Fx.cutIn(o)
	local rk = o.rar or "Common"
	local ti = RORD[rk] or 0
	local dur = CI_DUR[rk] or 1.4
	local C = C3[o.el or ""] or C3.Light
	local ultra = rk == "Ultra"
	local root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = o.parent or screen })
	local dim = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = root })
	-- 960×540 の枠（画面の高さに合わせて拡大）
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 540), ZIndex = 51, Parent = root })
	local sc = scaleOf(stage)
	local function fit()
		sc.Scale = root.AbsoluteSize.Y / 540
	end
	fit()
	-- 光の筋（中心から回る）
	local rays = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(326, 270), Size = UDim2.fromOffset(10, 10), ZIndex = 51, Parent = stage })
	local rs = scaleOf(rays)
	local rayBars = {}
	for i = 0, 11 do
		local col = if ultra then (if i % 2 == 0 then Color3.fromHex("#ff3a3a") else Color3.fromHex("#ffd84a")) else (if i % 2 == 0 then C[3] else C[1])
		local bar = UI.frame({ BackgroundColor3 = col, BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1100, if i % 2 == 0 then 34 else 10), Rotation = i * 15, ZIndex = 51, Parent = rays })
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.2), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = bar
		rayBars[i + 1] = bar
	end
	-- 帯
	local bandCol = if ultra then { Color3.fromHex("#1a0004"), Color3.fromHex("#6a0a14") } else { C[6], C[4]:Lerp(Color3.new(0, 0, 0), 0.2) }
	local edge = if ti >= 3 then Color3.fromHex("#ffd84a") else C[1]
	local band = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(480, 270), Size = UDim2.fromOffset(2400, 240), Rotation = -7, ZIndex = 52, Parent = stage })
	local bg = Instance.new("UIGradient")
	bg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, bandCol[1]), ColorSequenceKeypoint.new(0.5, bandCol[2]), ColorSequenceKeypoint.new(1, bandCol[1]) })
	bg.Parent = band
	for _, yy in { 0, 1 } do
		UI.frame({ BackgroundColor3 = edge, AnchorPoint = Vector2.new(0, yy), Position = UDim2.fromScale(0, yy), Size = UDim2.new(1, 0, 0, 6), ZIndex = 53, Parent = band })
	end
	-- 流れる線
	local lines = {}
	for i = 1, 14 do
		local ln = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if i % 2 == 0 then 0.8 else 0.9, Size = UDim2.fromOffset(if i % 3 == 0 then 4 else 2, 240), ZIndex = 53, Parent = band })
		lines[i] = { f = ln, x = i * 171 % 2400 }
	end
	local acc1 = UI.frame({ BackgroundColor3 = if ti >= 3 then edge else C[3], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(480, 140), Size = UDim2.fromOffset(2400, 10), Rotation = -7, ZIndex = 52, Parent = stage })
	local acc2 = acc1:Clone()
	acc2.Position = UDim2.fromOffset(480, 400)
	acc2.Parent = stage
	-- キャラ（残像つき）
	local arts = {}
	for i = 2, 0, -1 do
		local a = Sprite.new("Mon/" .. tostring(o.mon), false, o.shiny)
		a.AnchorPoint = Vector2.new(0.5, 1)
		a.Size = UDim2.fromOffset(260, 260)
		a.ScaleType = Enum.ScaleType.Fit
		a.Position = UDim2.fromOffset(200, 420)
		a.ZIndex = 54
		a.ImageTransparency = if i > 0 then 0.55 else 0
		a.Parent = stage
		arts[i] = a
	end
	-- 文字
	local sub = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(360, 196), Size = UDim2.fromOffset(560, 28), ZIndex = 55, Parent = stage })
	UI.hlist(sub, 8)
	local tagL = UI.text({ Text = o.tag or "奥義", TextSize = 18, TextColor3 = C[6], BackgroundTransparency = 0, BackgroundColor3 = C[2], Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, ZIndex = 55, Parent = sub })
	UI.noStroke(tagL)
	UI.pad(tagL, 8, 0)
	local subL = UI.text({ Text = o.sub or "", TextSize = 20, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 55, Parent = sub })
	local name = o.name or ""
	local letters = {}
	local lx = 360
	local fs = if ultra then 62 else 54
	-- 長い名前は画面からはみ出さないよう文字を小さくする
	local units = 0
	for _, cp in utf8.codes(name) do
		units += if cp < 128 then 0.55 else 1
	end
	local avail = 940 - lx
	local cnt = utf8.len(name) or 0
	if units > 0 and units * fs + cnt * 2 > avail then
		fs = math.max(26, math.floor((avail - cnt * 2) / units))
	end
	for _, cp in utf8.codes(name) do
		local ch = utf8.char(cp)
		local w = if cp < 128 then fs * 0.55 else fs
		local l = UI.text({ Text = ch, TextSize = fs, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lx + w / 2, 262), Size = UDim2.fromOffset(w + 8, fs + 8), TextTransparency = 1, ZIndex = 56, Parent = stage })
		local ls = l:FindFirstChildOfClass("UIStroke")
		if ls then
			ls.Color = C[6]
			ls.Thickness = 4
			ls.Transparency = 1
		end
		table.insert(letters, { l = l, s = scaleOf(l), st = ls })
		lx += w + 2
	end
	-- 判（レジェンド以上）
	local stamp, ssc
	if ti >= 3 then
		-- レア度の判：色の板（グラデーション）の上に白い文字。文字にグラデーションがかかって読めなかったので分けた。名前の下に置く
		-- 「奥義」の札の前（同じ行）に並べる。名前の下に斜めに置くと浮いて見えた
		stamp = UI.frame({ Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = 0, ZIndex = 57, Parent = sub })
		UI.corner(stamp, 6)
		UI.grad(stamp, if ultra then Color3.fromHex("#ff5a3a") else Color3.fromHex("#ffe066"), if ultra then Color3.fromHex("#a8101e") else Color3.fromHex("#e8a020"), 90)
		local stt = UI.text({ Name = "T", Text = if ultra then "ULTRA RARE" elseif rk == "Mythic" then "MYTHIC" else "LEGEND", TextSize = 17, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, TextTransparency = 1, ZIndex = 58, Parent = stamp })
		UI.pad(stt, 10, 0)
		local bs = UI.stroke(stamp)
		bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bs.Color = if ultra then Color3.fromHex("#ffd84a") else Color3.new(1, 1, 1)
		bs.Thickness = 2
		ssc = scaleOf(stamp)
		stamp.BackgroundTransparency = 1
		bs.Transparency = 1
	end
	-- きらめき（エピック以上）
	local sparks = {}
	local nsp = ({ 0, 0, 10, 18, 26, 34 })[ti + 1] or 0
	local spc = if rk == "Mythic" then { "#ff8a8a", "#ffe066", "#7ae06a", "#6ad0ff", "#c89aff" } elseif ultra then { "#ffd84a", "#ff5a3a", "#ffffff" } else { "#ffffff", "#ffe58a" }
	for i = 1, nsp do
		local s = (if ti >= 4 then 10 else 7) + math.random(0, 3) * 2
		local f = UI.frame({ BackgroundColor3 = Color3.fromHex(spc[(i - 1) % #spc + 1]), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.random(0, 960), 120 + math.random(0, 300)), Size = UDim2.fromOffset(s, s), Rotation = 45, BackgroundTransparency = 1, ZIndex = 56, Parent = stage })
		table.insert(sparks, { f = f, d = dur * 0.12 + math.random() * dur * 0.6, sc = scaleOf(f) })
	end
	local black = if ultra then UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.fromScale(1, 1), ZIndex = 53, Parent = root }) else nil
	local white = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = root })
	local stamped = false
	run(dur, root, function(t)
		fit()
		local p = steps(t / dur, 28)
		dim.BackgroundTransparency = 1 - 0.55 * kf(p, { { 0, 0 }, { 0.1, 1 }, { 0.85, 1 }, { 1, 0 } })
		rs.Scale = kf(p, { { 0, 0.4 }, { 0.18, 1 }, { 0.82, 1.1 }, { 1, 1.3 } })
		rays.Rotation = kf(p, { { 0, 0 }, { 0.18, 20 }, { 0.82, 70 }, { 1, 85 } })
		local ra = kf(p, { { 0, 1 }, { 0.18, 0.35 }, { 0.82, 0.35 }, { 1, 1 } })
		for i, b in rayBars do
			b.BackgroundTransparency = ra
			if rk == "Mythic" then
				b.BackgroundColor3 = Color3.fromHSV((t / (dur * 0.3) + i * 0.08) % 1, 0.55, 1)
			end
		end
		band.Position = UDim2.fromOffset(480 + kf(p, { { 0, -2500 }, { 0.13, 0 } }), 270)
		band.Size = UDim2.fromOffset(2400, 240 * kf(p, { { 0, 1 }, { 0.84, 1 }, { 1, 0 } }))
		for _, ln in lines do
			ln.f.Position = UDim2.fromOffset((ln.x - t * 1400 / dur * 1.0) % 2400, 0)
		end
		acc1.Position = UDim2.fromOffset(480 + kf(p, { { 0, 2600 }, { 0.17, 0 } }), 140 + kf(p, { { 0.84, 0 }, { 1, -60 } }))
		acc2.Position = UDim2.fromOffset(480 + kf(p, { { 0, -2600 }, { 0.2, 0 } }), 400 + kf(p, { { 0.84, 0 }, { 1, 60 } }))
		acc1.BackgroundTransparency = kf(p, { { 0.84, 0 }, { 1, 1 } })
		acc2.BackgroundTransparency = acc1.BackgroundTransparency
		for i = 0, 2 do
			local a = arts[i]
			local ax = kf(p, { { 0, 520 + i * 60 }, { 0.16 + i * 0.03, -i * 22 }, { 0.8, -14 - i * 30 }, { 1, -40 } })
			a.Position = UDim2.fromOffset(200 + ax, 420)
			local base = if i > 0 then kf(p, { { 0, 0.55 }, { 0.16 + i * 0.03, 0.65 }, { 0.8, 1 } }) else kf(p, { { 0.8, 0 }, { 1, 1 } })
			a.ImageTransparency = base
			if ultra and i == 0 then
				local v = kf(p, { { 0, 0 }, { 0.3, 0 }, { 0.36, 1 } })
				a.ImageColor3 = Color3.new(v, v, v)
			end
		end
		local s0, s1 = if ultra then 0.36 else 0.2, if ultra then 0.42 else 0.28
		local sa = kf(p, { { 0, 1 }, { s0, 1 }, { s1, 0 }, { 0.84, 0 }, { 1, 1 } })
		sub.Position = UDim2.fromOffset(360 + kf(p, { { s0, -60 }, { s1, 0 } }), 196)
		tagL.TextTransparency = sa
		tagL.BackgroundTransparency = sa
		subL.TextTransparency = sa
		local sst = subL:FindFirstChildOfClass("UIStroke")
		if sst then
			sst.Transparency = sa
		end
		local nfade = kf(p, { { 0.84, 0 }, { 1, 1 } })
		for i, L in letters do
			local q = steps(math.clamp((t - dur * (if ultra then 0.4 else 0.26) - (i - 1) * 0.055) / 0.16, 0, 1), 5)
			local started = t >= dur * (if ultra then 0.4 else 0.26) + (i - 1) * 0.055
			L.s.Scale = kf(q, { { 0, 3 }, { 0.5, 0.9 }, { 1, 1 } }) * (1 + 0.15 * nfade)
			L.l.Rotation = kf(q, { { 0, -8 }, { 0.5, 0 } })
			local a = if started then math.max(kf(q, { { 0, 1 }, { 0.5, 0 } }), nfade) else 1
			L.l.TextTransparency = a
			if L.st then
				L.st.Transparency = a
			end
		end
		if stamp then
			local a0 = if ultra then 0.44 else 0.34
			local a1 = if ultra then 0.5 else 0.4
			ssc.Scale = kf(p, { { a0, 4 }, { a1, 0.9 }, { 0.84, 1 } })
			local sa2 = kf(p, { { a0, 1 }, { a1, 0 }, { 0.84, 0 }, { 1, 1 } })
			stamp.BackgroundTransparency = sa2
			local bs = stamp:FindFirstChildOfClass("UIStroke")
			if bs then
				bs.Transparency = sa2
			end
			local stt = stamp:FindFirstChild("T") :: TextLabel?
			if stt then
				stt.TextTransparency = sa2
				local ts = stt:FindFirstChildOfClass("UIStroke")
				if ts then
					ts.Transparency = sa2
				end
			end
			if not stamped and p >= a1 then
				stamped = true
				if Fx.onShake then
					Fx.onShake(if ultra then 12 else 6, 0.26)
				end
			end
		end
		for _, s in sparks do
			local q = steps(math.clamp((t - s.d) / 0.42, 0, 1), 6)
			local on = t >= s.d and q < 1
			s.sc.Scale = kf(q, { { 0, 0 }, { 0.5, 1.2 }, { 1, 0 } })
			s.f.Rotation = 45 + q * 90
			s.f.BackgroundTransparency = if on then kf(q, { { 0, 1 }, { 0.5, 0 }, { 1, 1 } }) else 1
		end
		if black then
			-- 暗転は0.5秒。真っ黒にはせず、うしろが少し透けて見えるくらい
			black.BackgroundTransparency = kf(t, { { 0, 0.3 }, { 0.4, 0.3 }, { 0.5, 1 } })
		end
		white.BackgroundTransparency = 1 - kf(p, { { 0, 0 }, { 0.02, 0.9 }, { 0.08, 0 }, { 0.8, 0 }, { 0.86, 0.85 }, { 1, 0 } })
	end)
	Fx.cutInUntil = os.clock() + dur -- このあいだは WAVE の表示を待たせる（重なって読めないので）
	return dur
end

--------------------------------------------------------------------------------
-- ふつうの攻撃（安いシューティングに見えないよう、属性ごとに見せ方を変える）
local function glowDisc(parent: Instance, col: Color3, size: number, tr: number): Frame
	local g = UI.frame({ BackgroundColor3 = col, BackgroundTransparency = tr, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 5, Parent = parent })
	UI.corner(g, 999)
	return g
end
Fx.glowDisc = glowDisc

-- 弾の後ろに残る粒（火は上へ、水は下へ落ち、草はくるくる、闇はけむりのように広がる）
function Fx.trail(x: number, y: number, el: string?, big: boolean?)
	local e = if el and C3[el] then el else "Light"
	local sz = (if big then 8 else 6) * (0.8 + math.random() * 0.4)
	local o = img("Fx/pt_" .. e, layer, sz, sz, 6)
	o.Position = UDim2.fromOffset(x, y)
	local sc = scaleOf(o)
	local dy = if e == "Fire" or e == "Light" then -10 elseif e == "Water" then 12 else 0
	local dx = (math.random() - 0.5) * 6
	local rot = (math.random() - 0.5) * 360
	local dur = if e == "Dark" then 0.45 else 0.32
	run(dur, o, function(t)
		local p = steps(t / dur, 6)
		o.Position = UDim2.fromOffset(x + dx * p, y + dy * p)
		sc.Scale = if e == "Dark" then 1 + p * 1.2 else 1 - p * 0.6
		o.Rotation = rot * p
		o.ImageTransparency = if e == "Dark" then 0.2 + p * 0.8 else p
	end)
end

-- 光の柱（上から落ちてくる）
function Fx.pillar(x: number, y: number, el: string?, big: boolean?)
	local C = C3[el or ""] or C3.Light
	local h = if big then 170 else 130
	local w = if big then 18 else 12
	local b = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, y + 4), Size = UDim2.fromOffset(w, 0), ZIndex = 7, Parent = layer })
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C[4]), ColorSequenceKeypoint.new(0.35, C[2]), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.65, C[2]), ColorSequenceKeypoint.new(1, C[4]) })
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.2) })
	g.Parent = b
	run(0.34, b, function(t)
		local p = steps(t / 0.34, 7)
		b.Size = UDim2.fromOffset(w * kf(p, { { 0, 0.4 }, { 0.3, 1.2 }, { 1, 0.1 } }), h * kf(p, { { 0, 0.2 }, { 0.2, 1 } }))
		b.BackgroundTransparency = kf(p, { { 0, 0 }, { 0.5, 0 }, { 1, 1 } })
	end)
end

-- 闇の爪：ななめの3本の線が走る
function Fx.claw(x: number, y: number, el: string?, big: boolean?)
	local C = C3[el or ""] or C3.Dark
	local len = if big then 40 else 28
	for i = -1, 1 do
		task.delay((i + 1) * 0.035, function()
			local bar = UI.frame({ BackgroundColor3 = C[3], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + i * 7, y + i * 3), Size = UDim2.fromOffset(0, 3), Rotation = -58, ZIndex = 8, Parent = layer })
			UI.corner(bar, 2)
			local st = UI.stroke(bar, C[6], 1, 0)
			local core = UI.frame({ BackgroundColor3 = C[1], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 0, 1), ZIndex = 9, Parent = bar })
			run(0.3, bar, function(t)
				local p = steps(t / 0.3, 6)
				bar.Size = UDim2.fromOffset(len * kf(p, { { 0, 0 }, { 0.35, 1 }, { 1, 1.1 } }), kf(p, { { 0, 3 }, { 0.35, 4 }, { 1, 1 } }))
				local a = kf(p, { { 0.5, 0 }, { 1, 1 } })
				bar.BackgroundTransparency = a
				core.BackgroundTransparency = a
				st.Transparency = a
			end)
		end)
	end
end

-- 当たったとき（属性ごと）
function Fx.hit(x: number, y: number, el: string?, big: boolean?, ang: number?)
	local e = if el and C3[el] then el else nil
	local C = C3[e or ""] or C3.Light
	-- 光の玉がふくらんで消える
	local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(2, 2), ZIndex = 6, Parent = layer })
	local d = glowDisc(holder, C[2], if big then 34 else 22, 0.2)
	local core = glowDisc(holder, C[1], if big then 16 else 10, 0)
	local sc = scaleOf(holder)
	run(0.26, holder, function(t)
		local p = steps(t / 0.26, 6)
		sc.Scale = kf(p, { { 0, 0.3 }, { 0.3, 1 }, { 1, 1.4 } })
		d.BackgroundTransparency = kf(p, { { 0, 0.2 }, { 0.3, 0.3 }, { 1, 1 } })
		core.BackgroundTransparency = kf(p, { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } })
	end)
	Fx.flash(x, y, e, if big then 28 else 18)
	Fx.sparks(x, y, ang or 0, if big then 8 else 5, C[2])
	if big then
		Fx.boom(x, y, 20, e)
	end
	if e == "Fire" then
		Fx.ring(x, y + 6, if big then 30 else 18, C[3], 3)
		Fx.parts(x, y, e, if big then 12 else 6, if big then 60 else 34, 18)
	elseif e == "Water" then
		Fx.ring(x, y + 8, if big then 32 else 20, C[2], 2)
		Fx.parts(x, y, e, if big then 12 else 6, if big then 50 else 30, -6)
	elseif e == "Grass" then
		Fx.parts(x, y, e, if big then 12 else 7, if big then 60 else 36, 10)
	elseif e == "Light" then
		Fx.pillar(x, y + 14, e, big)
		Fx.parts(x, y, e, if big then 12 else 6, if big then 60 else 34, 14)
	elseif e == "Dark" then
		Fx.claw(x, y, e, big)
		Fx.parts(x, y, e, if big then 10 else 5, if big then 50 else 28, 4)
	else
		Fx.parts(x, y, nil, 5, 30, 8)
	end
end

-- 細い光の線（向き ang、長さ len）。fn(p) で毎フレーム動かす
local function bar(parent: Instance, len: number, th: number, col: Color3, z: number, tailFade: boolean?): Frame
	local b = UI.frame({ BackgroundColor3 = col, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(len, th), ZIndex = z, Parent = parent })
	UI.corner(b, 999)
	if tailFade then
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 0) })
		g.Parent = b
	end
	return b
end

-- 撃った瞬間の光（銃口の光のような十字＋光の玉）
function Fx.muzzle(x: number, y: number, el: string?, ang: number, big: boolean?)
	local C = C3[el or ""] or C3.Light
	local h = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(2, 2), Rotation = ang, ZIndex = 8, Parent = layer })
	local k = if big then 1.5 else 1
	local d = glowDisc(h, C[2], 16 * k, 0.25)
	d.ZIndex = 8
	local a = bar(h, 22 * k, 4, C[1], 9)
	a.AnchorPoint = Vector2.new(0, 0.5)
	local b2 = bar(h, 12 * k, 3, C[1], 9)
	b2.AnchorPoint = Vector2.new(0.5, 0.5)
	b2.Rotation = 90
	local sc = scaleOf(h)
	run(0.12, h, function(t)
		local p = steps(t / 0.12, 4)
		sc.Scale = kf(p, { { 0, 0.5 }, { 0.3, 1.1 }, { 1, 0.6 } })
		local tr = kf(p, { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } })
		a.BackgroundTransparency = tr
		b2.BackgroundTransparency = tr
		d.BackgroundTransparency = 0.25 + 0.75 * tr
	end)
end

-- 火花：当たった向き（ang）の先へ細い線が散る
function Fx.sparks(x: number, y: number, ang: number, n: number, col: Color3)
	for _ = 1, n do
		local a = ang + (math.random() - 0.5) * 140
		local r = math.rad(a)
		local dist = 12 + math.random() * 18
		local h = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(2, 2), Rotation = a, ZIndex = 8, Parent = layer })
		local b = bar(h, 5 + math.random() * 5, 2, if math.random() < 0.5 then Color3.new(1, 1, 1) else col, 8)
		local dur = 0.16 + math.random() * 0.1
		run(dur, h, function(t)
			local p = steps(t / dur, 5)
			h.Position = UDim2.fromOffset(math.floor(x + math.cos(r) * dist * p), math.floor(y + math.sin(r) * dist * p))
			b.BackgroundTransparency = kf(p, { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } })
		end)
	end
end

-- けむり：灰色の丸がふくらみながら上へ消える
function Fx.smoke(x: number, y: number, r: number, n: number?)
	for i = 1, n or 5 do
		local ox, oy = (math.random() - 0.5) * r * 1.4, (math.random() - 0.5) * r * 0.8
		local sz = r * (0.5 + math.random() * 0.5)
		local shade = 70 + math.random(0, 40)
		local o = UI.frame({ BackgroundColor3 = Color3.fromRGB(shade, shade, shade + 10), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + ox, y + oy), Size = UDim2.fromOffset(sz, sz), ZIndex = 5, Parent = layer })
		UI.corner(o, 999)
		local st = UI.stroke(o, Color3.fromRGB(30, 30, 40), 1, 0.6)
		local sc = scaleOf(o)
		local dl = 0.08 + i * 0.03
		local dur = 0.7 + math.random() * 0.3
		run(dur + dl, o, function(t)
			local p = steps(math.max(0, t - dl) / dur, 10)
			if t < dl then
				return
			end
			o.Position = UDim2.fromOffset(math.floor(x + ox), math.floor(y + oy - 14 * p))
			sc.Scale = 0.6 + 0.7 * p
			o.BackgroundTransparency = kf(p, { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } })
			st.Transparency = kf(p, { { 0, 0.5 }, { 1, 1 } })
		end)
	end
end

-- 爆発：白い芯 → 黄 → 橙 → 赤黒と色が変わる火の玉がいくつか＋白い輪＋けむり
local BOOM = { Color3.new(1, 1, 1), Color3.fromHex("#fff3a0"), Color3.fromHex("#ffc23a"), Color3.fromHex("#ff7a1e"), Color3.fromHex("#c8321a"), Color3.fromHex("#4a1a14") }
function Fx.boom(x: number, y: number, r: number, el: string?)
	local C = C3[el or ""]
	local pal = if C and el ~= "Fire" then { C[1], C[1], C[2], C[3], C[4], C[6] } else BOOM
	for i = 1, 6 do
		local ox, oy = if i == 1 then 0 else (math.random() - 0.5) * r * 1.1, if i == 1 then 0 else (math.random() - 0.5) * r * 0.7
		local sz = if i == 1 then r * 1.2 else r * (0.5 + math.random() * 0.45)
		local o = UI.frame({ BackgroundColor3 = pal[1], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + ox, y + oy), Size = UDim2.fromOffset(sz, sz), ZIndex = 7, Parent = layer })
		UI.corner(o, 999)
		local sc = scaleOf(o)
		local dl = if i == 1 then 0 else math.random() * 0.08
		local dur = 0.32 + math.random() * 0.12
		o.Visible = dl == 0
		run(dur + dl, o, function(t)
			if t < dl then
				return
			end
			o.Visible = true
			local p = steps((t - dl) / dur, 8)
			sc.Scale = kf(p, { { 0, 0.3 }, { 0.25, 1 }, { 1, 1.15 } })
			local ci = math.clamp(1 + math.floor(p * 5.99), 1, 6)
			o.BackgroundColor3 = pal[ci]
			o.BackgroundTransparency = kf(p, { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } })
		end)
	end
	Fx.ring(x, y, r * 1.3, Color3.new(1, 1, 1), 2)
	Fx.smoke(x, y - r * 0.2, r * 0.8, 5)
end

-- 弾の見せ方（参考：速い光の線）。返り値：毎フレーム位置を決める関数
-- 飛ぶ時間はサーバーと同じ（距離÷460秒）なので、数字が出るのと当たるのがそろう
function Fx.missile(x0: number, y0: number, el: string?, big: boolean?)
	local e = if el and C3[el] then el else "Light"
	local C = C3[e]
	local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x0, y0), Size = UDim2.fromOffset(2, 2), ZIndex = 7, Parent = layer })
	local k = if big then 1.5 else 1
	-- 外側の色の光 → 内側の白い芯（後ろへ行くほど薄い）
	local glow = bar(holder, 34 * k, 7 * k, C[3], 6, true)
	glow.BackgroundTransparency = 0.35
	local mid = bar(holder, 28 * k, 4 * k, C[2], 7, true)
	local core = bar(holder, 20 * k, 2, Color3.new(1, 1, 1), 8, true)
	-- 先の光の玉（属性の弾の絵を小さく）
	local head = img("Fx/pj_" .. e, holder, 10 * k, 10 * k, 8)
	head.Position = UDim2.fromScale(0.5, 0.5)
	local arc = ({ Fire = 8, Water = 12, Grass = 0, Light = 0, Dark = 0 })[e] * k
	local lx, ly = x0, y0
	local trailT = 0
	return holder, function(p: number, sx: number, sy: number, tx: number, ty: number, dt: number)
		local x = sx + (tx - sx) * p
		local y = sy + (ty - sy) * p - arc * 4 * p * (1 - p)
		holder.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
		local vx, vy = x - lx, y - ly
		if vx * vx + vy * vy > 0.01 then
			holder.Rotation = math.deg(math.atan2(vy, vx))
		elseif p == 0 then
			holder.Rotation = math.deg(math.atan2(ty - sy, tx - sx))
		end
		-- 出たばかりは線が短い（銃口から伸びる）
		local grow = math.min(1, p * 4)
		glow.Size = UDim2.fromOffset(34 * k * grow, 7 * k)
		mid.Size = UDim2.fromOffset(28 * k * grow, 4 * k)
		core.Size = UDim2.fromOffset(20 * k * grow, 2)
		head.Rotation = math.floor(p * 12) * 30
		trailT += dt
		if trailT > (if big then 0.025 else 0.045) then
			trailT = 0
			Fx.trail(x, y, e, big)
		end
		lx, ly = x, y
		return x, y
	end, e
end

--------------------------------------------------------------------------------
-- ボスの前の警告アニメ（ストーリー）。絵は Warn/（tools/warn_cut.py）。lv 1＝中ボス、2＝ラスボス（ドクロ）
-- 帯が左右からすべりこみ、マークがはねて、文字がたたきつけられる。長さ（秒）を返す
function Fx.warn(lv: number): number
	if not screen then
		return 0
	end
	local big = lv >= 2
	local DUR = if big then 2.6 else 1.7
	local root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = screen })
	local dim = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = root })
	local red = UI.frame({ BackgroundColor3 = Color3.fromRGB(150, 0, 10), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = root })
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 540), ZIndex = 61, Parent = root })
	local BW, BH = 1400, if big then 50 else 64
	local bands = {}
	local rows = if big then { 70, 120, 470, 520 } else { 150, 410 }
	for i, y in rows do
		local b = img("Warn/band", stage, BW, BH, 61)
		b.Position = UDim2.fromOffset(480, y)
		table.insert(bands, { o = b, y = y, dir = if i % 2 == 1 then 1 else -1 })
	end
	local mark = img(if big then "Warn/skull" else "Warn/mark", stage, if big then 230 else 132, if big then 234 else 112, 62)
	local my = if big then 225 else 225
	mark.Position = UDim2.fromOffset(480, my)
	mark.ImageTransparency = 1
	local ms = scaleOf(mark)
	local word = img(if big then "Warn/danger" else "Warn/warning", stage, 416, if big then 105 else 100, 63)
	local wy = if big then 395 else 330
	word.Position = UDim2.fromOffset(480, wy)
	word.ImageTransparency = 1
	local wsc = scaleOf(word)
	local T0 = if big then 0.9 else 0.25 -- 文字が出る時
	run(DUR, root, function(t)
		local env = math.clamp(t / 0.15, 0, 1) * math.clamp((DUR - t) / 0.25, 0, 1)
		dim.BackgroundTransparency = 1 - (if big then 0.6 else 0.45) * env
		if big then
			-- 赤いフラッシュ2回と、ずっとゆっくり明滅
			local f = 0
			for _, ti in { 0, 0.35 } do
				if t >= ti then
					f = math.max(f, 1 - (t - ti) / 0.25)
				end
			end
			red.BackgroundTransparency = 1 - math.max(f * 0.55, (0.12 + 0.08 * math.sin(t * 9)) * env)
		end
		-- 帯：はしから 0.25 秒ですべりこみ、そのあとゆっくり流れる
		local inP = 1 - (1 - math.clamp(t / 0.25, 0, 1)) ^ 3
		for _, b in bands do
			local x = 480 + b.dir * ((1 - inP) * -BW + t * (if big then 120 else 50))
			b.o.Position = UDim2.fromOffset(x, b.y)
			b.o.ImageTransparency = 1 - env
		end
		-- マーク（中ボス：はねて2回ドクン／ラスボス：ドクロが下からせり上がって、ふるえる）
		if big then
			local p = math.clamp((t - 0.15) / 0.5, 0, 1)
			local e = 1 - (1 - p) ^ 3
			local jx, jy = 0, 0
			if t > 0.65 then
				jx, jy = math.random(-3, 3), math.random(-2, 2)
			end
			mark.Position = UDim2.fromOffset(480 + jx, my + (1 - e) * 120 + jy)
			ms.Scale = 0.6 + 0.4 * e + (if t > 0.65 then 0.06 * math.max(0, math.sin((t - 0.65) * math.pi * 3.2)) else 0)
			mark.ImageTransparency = 1 - math.min(p * 2, 1) * env
		else
			local p = math.clamp(t / 0.25, 0, 1)
			local back = 1 + 2.7 * (p - 1) ^ 3 + 1.7 * (p - 1) ^ 2
			ms.Scale = (if p < 1 then back else 1) + (if t > 0.25 and t < 1.2 then 0.15 * math.max(0, math.sin((t - 0.25) * math.pi * 2.2)) else 0)
			mark.ImageTransparency = 1 - (if t > 0 then 1 else 0) * env
		end
		-- 文字：大きい所からたたきつける → 点滅
		if t >= T0 then
			local q = math.clamp((t - T0) / 0.13, 0, 1)
			wsc.Scale = (if big then 2.6 else 1.8) - (if big then 1.6 else 0.8) * q
			local blink = (t > T0 + 0.25 and t < T0 + 0.85 and math.floor((t - T0) / 0.12) % 2 == 1)
			word.ImageTransparency = 1 - (if blink then 0.45 else 1) * env * q
			if big and t > T0 + 0.13 then
				word.Position = UDim2.fromOffset(480 + math.random(-2, 2), wy + math.random(-1, 1))
			end
		end
	end)
	return DUR
end

--------------------------------------------------------------------------------
-- 描きおこしの技エフェクト（連番シート）：アトラス（FxSheet）から1コマずつ切りかえて再生する
local RS = game:GetService("ReplicatedStorage")
local SHEETS = require(RS:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("FxSheets"))
local AtlasMod = RS.Shared:WaitForChild("Sprites"):FindFirstChild("Atlas")
local ATL = if AtlasMod then require(AtlasMod) else { ids = {}, at = {} }
local FXIDS = ATL.ids.FxSheet or {}
local FXAT = ATL.at.FxSheet or {}
task.spawn(function()
	local list = {}
	for _, id in FXIDS do
		table.insert(list, "rbxassetid://" .. id)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

-- name：シートの名前（hit_Fire など）／x,y：ワールドの位置／sz：大きさ／dur：秒
-- o.g＝足元（y）に絵の下をそろえる、o.fl＝左右反転、o.at＋o.cb＝その時（0〜1）に cb を呼ぶ、o.dl＝待ってから始める
function Fx.sheet(name: string, x: number, y: number, sz: number, dur: number, o: any?)
	o = o or {}
	local S = SHEETS[name]
	if not S or not FXAT[name .. "_0"] or not layer then
		if o.cb then
			task.delay((o.dl or 0) + dur * (o.at or 0.3), o.cb)
		end
		return
	end
	local function start()
		if not layer then
			return
		end
		local l = Instance.new("ImageLabel")
		l.BackgroundTransparency = 1
		l.ResampleMode = Enum.ResamplerMode.Pixelated
		l.Size = UDim2.fromOffset(sz, sz)
		-- ay＝絵のどの高さを (x, y) に合わせるか（0〜1）。g＝絵の下のふち（S.b）を足もとに合わせる
		l.AnchorPoint = Vector2.new(0.5, if o.ay then o.ay elseif o.g then S.b else 0.5)
		l.Position = UDim2.fromOffset(x, y)
		l.ZIndex = o.z or 6000
		l.Parent = layer
		local last = -1
		run(dur, l, function(t)
			if o.fade then
				-- 最後のコマで絵が残るシート（古代樹など）は、終わりぎわに消していく
				l.ImageTransparency = math.clamp((t / dur - 0.8) / 0.2, 0, 1)
			end
			local i = math.min(S.n - 1, math.floor(t / dur * S.n))
			if i ~= last then
				last = i
				local r = FXAT[name .. "_" .. i]
				if r then
					l.Image = "rbxassetid://" .. FXIDS[r[1]]
					l.ImageRectOffset = Vector2.new(r[2], r[3])
					l.ImageRectSize = Vector2.new(r[4], r[5])
				end
			end
		end)
		if o.cb then
			task.delay(dur * (o.at or 0.3), o.cb)
		end
	end
	if o.dl and o.dl > 0 then
		task.delay(o.dl, start)
	else
		start()
	end
end

-- 技が当たった所（属性ごとの描きおこし）
function Fx.sig(x: number, y: number, el: string?, k: number?)
	k = k or 1
	local e = if el and C3[el] then el else "Light"
	if e == "Water" then
		Fx.sheet("hit_water", x, y + 6, 92 * k, 0.46, { g = true })
	else
		Fx.sheet("hit_" .. string.lower(e), x, y - 22 * k, 84 * k, 0.44)
	end
end

-- 奥義：敵 list（{x,y,dh}）に属性ごとの大技。cx,cy は画面の真ん中
function Fx.storm(el: string?, list, cx: number, cy: number, onHit: ((any) -> ())?)
	local e = if el and C3[el] then el else "Light"
	local function one(name, en, i, gap, sz, dur, at, sh)
		Fx.sheet(name, en.x, en.y + 8, sz, dur, { g = true, dl = i * gap, at = at, cb = function()
			if onHit then
				onHit(en)
			end
		end })
	end
	if e == "Dark" then
		Fx.sheet("ult_dark", cx, cy, 340, 1.2, { at = 0.66, cb = function()
			for i, en in list do
				Fx.sheet("hit_dark", en.x, en.y - (en.dh or 40) * 0.4, 110, 0.48, { dl = (i - 1) * 0.03 })
				if onHit then
					onHit(en)
				end
			end
		end })
		return
	end
	if e == "Water" then
		table.sort(list, function(a, b)
			return a.x < b.x
		end)
	end
	local P = ({ Fire = { "ult_fire", 0.08, 160, 0.95, 0.2 }, Water = { "ult_water", 0.07, 165, 0.9, 0.3 }, Grass = { "ult_grass", 0.06, 160, 0.9, 0.3 }, Light = { "ult_light", 0.065, 170, 0.9, 0.25 } })[e]
	for i, en in list do
		one(P[1], en, i - 1, P[2], P[3], P[4], P[5])
	end
	if e == "Fire" then
		for i = 0, 4 do
			Fx.sheet("ult_fire", cx - 260 + math.random() * 520, cy - 80 + math.random() * 220, 110, 0.9, { g = true, dl = 0.12 + i * 0.13 })
		end
	end
end

-- シークレットの専用技・奥義（描きおこし sec_<名前>_waza / sec_<名前>_ult。無いあいだは属性の絵で代わりに出す）
local SECFB = { rd_sun = { "hit_light", "ult_light", "Light" }, rd_moon = { "hit_dark", "ult_dark", "Dark" }, rd_lava = { "hit_fire", "ult_fire", "Fire" }, rd_sea = { "hit_water", "ult_water", "Water" }, rd_tree = { "hit_grass", "ult_grass", "Grass" }, rd_gold = { "hit_light", "ult_light", "Light" }, noel = { "hit_light", "ult_light", "Light" }, lilith = { "hit_water", "ult_water", "Water" }, nocturne = { "hit_dark", "ult_dark", "Dark" }, phoenix = { "hit_fire", "ult_fire", "Fire" }, hana = { "hit_light", "ult_light", "Light" }, volk = { "hit_fire", "ult_fire", "Fire" }, alicia = { "hit_light", "ult_light", "Light" }, ruria = { "hit_water", "ult_water", "Water" }, hades = { "hit_dark", "ult_dark", "Dark" }, cerb = { "hit_dark", "ult_dark", "Dark" }, alice = { "hit_light", "ult_light", "Light" }, cind = { "hit_light", "ult_light", "Light" } }
local function secSh(k: string, waza: boolean): string
	local n = "sec_" .. k .. (if waza then "_waza" else "_ult")
	if SHEETS[n] and FXAT[n .. "_0"] then
		return n
	end
	local f = SECFB[k] or SECFB.lilith
	return if waza then f[1] else f[2]
end
-- 水の輪（だ円がひろがって消える）
function Fx.ringC(x: number, y: number, col: Color3, r: number, dur: number)
	if not layer then
		return
	end
	local c = Instance.new("Frame")
	c.BackgroundTransparency = 1
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.fromOffset(x, y)
	c.Size = UDim2.fromOffset(8, 5)
	c.ZIndex = 6040
	c.Parent = layer
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(1, 0)
	cr.Parent = c
	local st = Instance.new("UIStroke")
	st.Color = col
	st.Thickness = 5
	st.Parent = c
	run(dur, c, function(t)
		local p = math.clamp(t / dur, 0, 1)
		local e = 1 - (1 - p) ^ 2
		c.Size = UDim2.fromOffset(8 + r * 2 * e, 5 + r * 1.2 * e)
		st.Transparency = p
		st.Thickness = 5 - 3 * p
		if p >= 1 then
			c:Destroy()
		end
	end)
end
-- 音符（♪の文字はどの端末にもある）がふわっと上がる
function Fx.notes(x: number, y: number, n: number)
	if not layer then
		return
	end
	for i = 1, n do
		task.delay((i - 1) * 0.1, function()
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Text = "♪"
			t.Font = Enum.Font.GothamBlack
			t.TextSize = 22
			t.TextColor3 = Color3.fromRGB(200, 245, 255)
			t.TextStrokeTransparency = 0.3
			t.TextStrokeColor3 = Color3.fromRGB(20, 60, 120)
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Size = UDim2.fromOffset(30, 30)
			t.ZIndex = 6060
			t.Parent = layer
			local dx = math.random(-40, 40)
			run(0.8, t, function(tt)
				local p = math.clamp(tt / 0.8, 0, 1)
				t.Position = UDim2.fromOffset(x + dx + math.sin(p * 6) * 6, y - p * 50)
				t.TextTransparency = p
				t.TextStrokeTransparency = 0.3 + 0.7 * p
				if p >= 1 then
					t:Destroy()
				end
			end)
		end)
	end
end
-- 金貨が空から降って、地面で水しぶき
function Fx.coinRain(cx: number, cy: number, n: number, dur: number)
	if not layer then
		return
	end
	for i = 1, n do
		task.delay(math.random() * dur, function()
			local tx, ty = cx - 380 + math.random() * 760, cy - 80 + math.random() * 240
			local c = Sprite.new("Icon/coin")
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.Size = UDim2.fromOffset(18, 18)
			c.ResampleMode = Enum.ResamplerMode.Default
			c.ZIndex = 6055
			c.Parent = layer
			local y0 = ty - 320
			local spin = math.random() * 360
			run(0.6, c, function(t)
				local p = math.clamp(t / 0.6, 0, 1)
				c.Position = UDim2.fromOffset(tx, y0 + (ty - y0) * p * p)
				c.Rotation = spin + p * 400
				if p >= 1 then
					c:Destroy()
					Fx.parts(tx, ty, "Water", 2, 30, 20)
				end
			end)
		end)
	end
end
function Fx.secWaza(k: string, x: number, y: number)
	local f = SECFB[k] or SECFB.lilith
	if k == "nocturne" then
		-- 黒いプレゼントが落ちてきて、ふくらんで大爆発（16コマ）
		Fx.sheet(secSh(k, true), x, y + 8, 175, 1.1, { g = true })
	elseif k == "volk" then
		-- 皇焔ブレス：大きな火の玉→竜の頭の炎→大爆発
		Fx.sheet(secSh(k, true), x, y, 170, 0.62)
		Fx.parts(x, y - 20, "Fire", 10, 70, 40)
	elseif k == "alicia" then
		-- ホーリードラゴンランス：光の竜の槍が刺さって十字に光る
		Fx.sheet(secSh(k, true), x, y - 10, 150, 0.5)
		Fx.parts(x, y - 20, "Light", 8, 60, 30)
	elseif k == "ruria" then
		-- アクアリング・セレナーデ：水の輪が2重に広がって、音符と泡がはじける
		Fx.ringC(x, y - 6, Color3.fromRGB(120, 220, 255), 120, 0.5)
		task.delay(0.12, function()
			Fx.ringC(x, y - 6, Color3.fromRGB(230, 250, 255), 90, 0.45)
		end)
		-- 水の輪のまん中（絵の高さの 57%）を敵の足もと（ほかの輪と同じ y-6）に合わせる。下のふち合わせだと 30px ほど上にずれていた
		Fx.sheet(secSh(k, true), x, y - 6, 200, 0.75, { ay = 0.57 })
		Fx.parts(x, y - 20, "Water", 12, 80, 40)
		Fx.notes(x, y - 30, 3)
	elseif k == "rd_sun" then
		-- ソーラーレオブレード：光の刃が刺さって太陽の輪が2重に広がる
		Fx.sheet(secSh(k, true), x, y - 10, 160, 0.5)
		Fx.ringC(x, y - 6, Color3.fromRGB(255, 220, 90), 90, 0.4)
		task.delay(0.1, function()
			Fx.ringC(x, y - 6, Color3.new(1, 1, 1), 60, 0.35)
		end)
		Fx.parts(x, y - 20, "Light", 10, 70, 40)
	elseif k == "rd_moon" then
		-- エクリプスファング：黒い月のキバがかみつき、紫の火花
		Fx.sheet(secSh(k, true), x, y - 10, 140, 0.45)
		Fx.sparks(x, y - 20, math.random() * 360, 8, Color3.fromRGB(170, 100, 255))
		Fx.parts(x, y - 20, "Dark", 8, 60, 30)
	elseif k == "rd_lava" then
		-- マグマナックル：拳の衝撃で地面ごと噴火（炎の柱＋爆発）
		Fx.boom(x, y - 16, 70, "Fire")
		Fx.sheet(secSh(k, true), x, y + 10, 190, 0.7, { g = true })
		Fx.parts(x, y - 20, "Fire", 14, 90, 60)
		if Fx.onShake then
			Fx.onShake(6, 0.2)
		end
	elseif k == "rd_sea" then
		-- タイダルトライデント：渦潮が巻いて水しぶき
		Fx.ringC(x, y - 4, Color3.fromRGB(90, 210, 255), 120, 0.5)
		task.delay(0.12, function()
			Fx.ringC(x, y - 4, Color3.fromRGB(220, 250, 255), 80, 0.45)
		end)
		Fx.sheet(secSh(k, true), x, y + 10, 190, 0.7, { g = true })
		Fx.parts(x, y - 20, "Water", 12, 80, 40)
	elseif k == "rd_gold" then
		-- ゴールドラッシュ：金貨と宝石がはじける
		Fx.sheet(secSh(k, true), x, y - 10, 120, 0.45)
		Fx.sparks(x, y - 20, math.random() * 360, 10, Color3.fromRGB(255, 210, 70))
		Fx.parts(x, y - 20, "Light", 6, 60, 30)
	elseif k == "lilith" then
		-- 足もとから氷の柱が立ち、光って砕ける
		Fx.sheet(secSh(k, true), x, y + 6, 140, 0.8, { g = true })
		Fx.parts(x, y - 20, f[3], 8, 50, 24)
	else
		Fx.sheet(secSh(k, true), x, y + 5, 120, 0.52, { g = true })
		Fx.parts(x, y - 20, f[3], 8, 50, 24)
	end
end
-- 範囲技の吹雪：k＝シークレットの名前、r＝半径。範囲より大きい氷の絵＋舞う雪
function Fx.field(k: string, x: number, y: number, r: number, el: string?)
	local f = SECFB[k] or SECFB.lilith
	Fx.sheet(secSh(k, false), x, y + 10, r * 2.4, 1.0, { g = true })
	for i = 0, 13 do
		task.delay(i * 0.03, function()
			local t = math.random() * math.pi * 2
			local d = math.random() * r
			Fx.parts(x + math.cos(t) * d, y - 20 + math.sin(t) * d * 0.6, el or f[3], 3, 70, 40)
		end)
	end
end
-- ピンクのヒョウの神（はなちんの奥義）：画面の端から端へ駆けぬける。dir＝1 で右へ、-1 で左へ。残像を3つ引く
function Fx.god(cx: number, y: number, dir: number, dur: number, k: number?, spr: string?, sw: number?, sh: number?, el: string?)
	if not layer then
		return
	end
	k = k or 1
	local w, h = (sw or 352) * k, (sh or 162) * k -- 元のドットのちょうど2倍（半端な倍率だとモザイクっぽくなる）
	local x0, x1 = cx - dir * 640, cx + dir * 640
	local imgs = {}
	for i = 2, 0, -1 do
		local l = Sprite.new(spr or "Fx/hana_god", dir < 0)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromOffset(w, h)
		l.ZIndex = 6100 - i
		l.ImageTransparency = if i == 0 then 0 else 0.55 + i * 0.15
		l.Parent = layer
		imgs[i] = l
	end
	local root = Instance.new("Folder")
	root.Parent = layer
	for _, l in imgs do
		l.Parent = root
	end
	run(dur + 0.12, root, function(t)
		for i, l in imgs do
			local p = math.clamp((t - i * 0.06) / dur, 0, 1)
			local e = p * p * (3 - 2 * p)
			local x = x0 + (x1 - x0) * e
			l.Position = UDim2.fromOffset(x, y + math.sin(p * math.pi) * -40)
			l.Rotation = dir * (-6 + 12 * p)
			if p >= 1 then
				l.Visible = false
			end
		end
	end)
	-- 通ったあとの火の粉
	for i = 0, 7 do
		task.delay(dur * i / 8, function()
			local p = i / 8
			Fx.parts(x0 + (x1 - x0) * p, y, el or "Light", 4, 70, 40)
		end)
	end
end
-- 皇帝流星（ヴォルカイザーの奥義）：左上の空から (tx,ty) へ燃える隕石が落ちてくる。落ちたら onLand
function Fx.meteor(tx: number, ty: number, dur: number, k: number, onLand: (() -> ())?)
	if not layer then
		return
	end
	local w, h = 206 * k, 144 * k
	local x0, y0 = tx - 420, ty - 520
	local l = Sprite.new("Fx/volk_meteor")
	l.AnchorPoint = Vector2.new(0.78, 0.72) -- 岩のところが着地点に来るように
	l.Size = UDim2.fromOffset(w, h)
	l.ZIndex = 6050
	l.Parent = layer
	local landed = false
	run(dur, l, function(t)
		local p = math.clamp(t / dur, 0, 1)
		local e = p * p
		l.Position = UDim2.fromOffset(x0 + (tx - x0) * e, y0 + (ty - y0) * e)
		if p >= 1 and not landed then
			landed = true
			l.Visible = false
			if onLand then
				onLand()
			end
		end
	end)
	for i = 0, 5 do
		task.delay(dur * i / 6, function()
			local p = (i / 6) ^ 2
			Fx.parts(x0 + (tx - x0) * p, y0 + (ty - y0) * p, "Fire", 3, 60, 30)
		end)
	end
end
-- list：画面の敵（{x,y}）。cx,cy：画面の真ん中。mx,my：奥義を出したモンスター。allies：味方の位置（ヒイラギの光）
-- 専用奥義の大きな絵：画面（縦380）に全部入るように、足もとを画面の下のほう（真ん中+UG）に置いて US の大きさで出す
local UG, US = 140, 370
function Fx.secUlt(k: string, list, cx: number, cy: number, mx: number, my: number, allies, onHit: ((any) -> ())?)
	local function each(gap: number)
		for i, en in list do
			task.delay((i - 1) * gap, function()
				Fx.secWaza(k, en.x, en.y)
				if onHit then
					onHit(en)
				end
			end)
		end
	end
	if k == "noel" then
		-- ミッドナイト・ミラクル：夜空の星がリースになり、光の竜が巻きついて聖なる光がはじける。敵ごとに星が爆ぜ、味方は回復の光
		Fx.sheet(secSh(k, false), cx, cy + UG, US, 1.5, { g = true, at = 0.6, cb = function()
			each(0.05)
		end })
		for _, a in allies or {} do
			Fx.sheet("buff", a.x, a.y + 6, 110, 0.76, { g = true, dl = 0.9 })
		end
	elseif k == "lilith" then
		-- 永遠の銀世界：雪の結晶→氷の魔法陣とオーロラ→氷の柱→氷の蓮が咲いて砕ける。敵ごとに氷の柱が立って砕ける
		-- 画面全体が凍りつくように：真ん中の大きな魔法陣に、左右にも少し遅れて魔法陣が広がる。敵ごとに大きな氷の柱がほぼ同時に立つ
		Fx.sheet(secSh(k, false), cx, cy + UG, US + 10, 1.8, { g = true, at = 0.5, cb = function()
			for i, en in list do
				task.delay((i - 1) * 0.03, function()
					Fx.sheet(secSh(k, true), en.x, en.y + 6, 200, 0.85, { g = true })
					Fx.parts(en.x, en.y - 24, "Water", 10, 70, 40)
					if onHit then
						onHit(en)
					end
				end)
			end
		end })
		Fx.sheet(secSh(k, false), cx - 300, cy + UG - 20, US * 0.8, 1.8, { g = true, dl = 0.15 })
		Fx.sheet(secSh(k, false), cx + 300, cy + UG - 20, US * 0.8, 1.8, { g = true, dl = 0.3 })
		-- 画面いっぱいの吹雪
		for i = 0, 59 do
			task.delay(i * 0.03, function()
				Fx.parts(cx - 380 + math.random() * 760, cy - 210 + math.random() * 380, "Water", 3, 110, 70)
			end)
		end
	elseif k == "hana" then
		-- 神豹降臨：ピンクのヒョウの神が画面の端から端へ5回駆けぬける（残像つき・通ったあとに花びらと火の粉）。
		-- 通るたびに近くの敵をツメでひっかき、最後に真ん中で神の魔法陣が光の柱→肉球→大爆発。敵ごとに引っかきが連鎖
		local passes = {
			{ -1, -150, 0.0 },
			{ 1, 40, 0.42 },
			{ -1, 150, 0.84 },
			{ 1, -60, 1.22 },
			{ -1, 70, 1.58 },
		}
		local hitDone = {}
		for pi, ps in passes do
			task.delay(ps[3], function()
				Fx.god(cx, cy + ps[2], ps[1], 1.25, 1)
				-- 通り道の敵をひっかく
				for _, en in list do
					if math.abs(en.y - (cy + ps[2])) < 140 and not hitDone[en] then
						hitDone[en] = true
						local dt = (en.x - (cx - ps[1] * 560)) * ps[1] / 1120 * 1.25
						task.delay(math.clamp(dt, 0, 1.25), function()
							Fx.sheet(secSh(k, true), en.x, en.y - 20, 150, 0.5)
						end)
					end
				end
				if Fx.onShake then
					Fx.onShake(5, 0.2)
				end
			end)
		end
		task.delay(1.95, function()
			Fx.sheet(secSh(k, false), cx, cy + UG, US + 30, 1.6, { g = true, at = 0.42, cb = function()
				if Fx.onShake then
					Fx.onShake(14, 0.5)
				end
				for i, en in list do
					task.delay((i - 1) * 0.025, function()
						Fx.sheet(secSh(k, true), en.x, en.y - 20, 170, 0.55)
						Fx.parts(en.x, en.y - 24, "Light", 8, 80, 50)
						if onHit then
							onHit(en)
						end
					end)
				end
			end })
			Fx.sheet(secSh(k, false), cx - 320, cy + UG - 20, US * 0.75, 1.6, { g = true, dl = 0.12 })
			Fx.sheet(secSh(k, false), cx + 320, cy + UG - 20, US * 0.75, 1.6, { g = true, dl = 0.24 })
		end)
		-- 画面いっぱいの花びら
		for i = 0, 70 do
			task.delay(i * 0.04, function()
				Fx.parts(cx - 400 + math.random() * 800, cy - 220 + math.random() * 400, "Light", 2, 90, 60)
			end)
		end
	elseif k == "volk" then
		-- 天焔・皇帝流星：赤い魔法陣が開き、空から隕石が敵ひとりずつに降りそそぐ（着弾ごとに爆発）。
		-- 最後に真ん中へ巨大な隕石が落ちて、きのこ雲→炎の柱の大爆発。画面が大きくゆれる
		local hitDone = {}
		Fx.sheet(secSh(k, false), cx, cy + UG, US + 20, 1.9, { g = true, dl = 1.25, at = 0.3, cb = function()
			if Fx.onShake then
				Fx.onShake(16, 0.6)
			end
			for i, en in list do
				if not hitDone[en] then
					hitDone[en] = true
					task.delay((i - 1) * 0.02, function()
						Fx.sheet(secSh(k, true), en.x, en.y, 170, 0.55)
						if onHit then
							onHit(en)
						end
					end)
				end
			end
		end })
		for i = 1, math.min(#list, 8) do
			local en = list[i]
			task.delay(0.1 + (i - 1) * 0.12, function()
				Fx.meteor(en.x, en.y - 10, 0.42, 0.8, function()
					hitDone[en] = true
					Fx.sheet(secSh(k, true), en.x, en.y, 180, 0.55)
					Fx.parts(en.x, en.y - 20, "Fire", 10, 90, 50)
					if Fx.onShake then
						Fx.onShake(5, 0.15)
					end
					if onHit then
						onHit(en)
					end
				end)
			end)
		end
		-- 狙いのない隕石も何発か（にぎやかに）
		for i = 0, 4 do
			task.delay(0.05 + i * 0.2, function()
				local tx, ty = cx - 340 + math.random() * 680, cy - 60 + math.random() * 200
				Fx.meteor(tx, ty, 0.45, 0.55, function()
					Fx.sheet("hit_fire", tx, ty, 120, 0.4)
				end)
			end)
		end
		task.delay(1.0, function()
			Fx.meteor(cx, cy + 40, 0.5, 1.6, nil)
		end)
		Fx.sheet(secSh(k, false), cx - 330, cy + UG - 20, US * 0.75, 1.7, { g = true, dl = 1.45 })
		Fx.sheet(secSh(k, false), cx + 330, cy + UG - 20, US * 0.75, 1.7, { g = true, dl = 1.6 })
		for i = 0, 50 do
			task.delay(i * 0.05, function()
				Fx.parts(cx - 400 + math.random() * 800, cy - 220 + math.random() * 400, "Fire", 2, 90, 60)
			end)
		end
	elseif k == "alicia" then
		-- 竜姫転身・セイクリッドブレス：金の魔法陣→光の柱→光の竜が立ちのぼってブレス→大爆発。
		-- そのあいだ光の竜が画面を3回横切り、敵ごとに光の槍が刺さる。味方は回復の光
		local passes = { { 1, -120, 0.0 }, { -1, 60, 0.6 }, { 1, 170, 1.2 } }
		for pi, ps in passes do
			task.delay(ps[3], function()
				Fx.god(cx, cy + ps[2], ps[1], 1.35, 1, "Fx/alicia_dragon", 366, 196, "Light")
				if Fx.onShake then
					Fx.onShake(4, 0.2)
				end
			end)
		end
		Fx.sheet(secSh(k, false), cx, cy + UG, US + 30, 1.8, { g = true, dl = 0.6, at = 0.5, cb = function()
			if Fx.onShake then
				Fx.onShake(14, 0.5)
			end
			each(0.03)
		end })
		Fx.sheet(secSh(k, false), cx - 320, cy + UG - 20, US * 0.7, 1.6, { g = true, dl = 0.8 })
		Fx.sheet(secSh(k, false), cx + 320, cy + UG - 20, US * 0.7, 1.6, { g = true, dl = 0.95 })
		for _, a in allies or {} do
			Fx.sheet("buff", a.x, a.y + 6, 110, 0.76, { g = true, dl = 1.4 })
		end
		for i = 0, 60 do
			task.delay(i * 0.04, function()
				Fx.parts(cx - 400 + math.random() * 800, cy - 220 + math.random() * 400, "Light", 2, 90, 60)
			end)
		end
	elseif k == "ruria" then
		-- 幸運の大噴水：水の魔法陣が開き、まん中に大きな噴水が噴き上がる。
		-- 敵ごとに足もとから水柱が立ち、空から金貨の雨。味方は回復の泡
		Fx.ringC(cx, cy + 60, Color3.fromRGB(120, 220, 255), 360, 0.9)
		task.delay(0.2, function()
			Fx.ringC(cx, cy + 60, Color3.fromRGB(255, 230, 120), 300, 0.9)
		end)
		Fx.notes(mx, my - 60, 5)
		-- まん中の大噴水（魔法陣→噴き上がり→金貨と水のかさ）。噴き上がる瞬間に敵ごとの水柱
		Fx.sheet(secSh(k, false), cx, cy + UG, US + 60, 2.0, { g = true, dl = 0.3, at = 0.45, cb = function()
			if Fx.onShake then
				Fx.onShake(14, 0.5)
			end
			for i, en in list do
				task.delay((i - 1) * 0.05, function()
					-- 敵の足もとにも小さな噴水が噴き上がる
					Fx.sheet(secSh(k, false), en.x, en.y + 14, 230, 1.1, { g = true })
					Fx.sheet(secSh(k, true), en.x, en.y + 10, 170, 0.6, { g = true, dl = 0.05 })
					Fx.parts(en.x, en.y - 30, "Water", 12, 90, 70)
					if onHit then
						onHit(en)
					end
				end)
			end
		end })
		-- 左右にも少しおくれて噴水
		Fx.sheet(secSh(k, false), cx - 330, cy + UG - 10, US * 0.75, 1.8, { g = true, dl = 0.55 })
		Fx.sheet(secSh(k, false), cx + 330, cy + UG - 10, US * 0.75, 1.8, { g = true, dl = 0.75 })
		-- 最後にもう一度、水の輪がひろがる
		task.delay(2.3, function()
			Fx.ringC(cx, cy + 60, Color3.fromRGB(200, 245, 255), 420, 0.8)
		end)
		-- 水が引いたあとに金貨の雨
		task.delay(1.9, function()
			Fx.coinRain(cx, cy, 45, 1.6)
		end)
		for _, a in allies or {} do
			Fx.sheet("buff", a.x, a.y + 6, 110, 0.76, { g = true, dl = 1.2 })
		end
		for i = 0, 50 do
			task.delay(i * 0.04, function()
				Fx.parts(cx - 400 + math.random() * 800, cy - 220 + math.random() * 400, "Water", 2, 90, 60)
			end)
		end
	elseif k == "hades" or k == "cerb" or k == "alice" or k == "cind" then
		-- 冥界祭・おとぎの国の目玉：まん中に大きな奥義（魔法陣→大爆発）、敵ごとに技の絵。画面が大きくゆれる
		Fx.sheet(secSh(k, false), cx, cy + UG, US + 20, 1.5, { g = true, at = 0.5, cb = function()
			if Fx.onShake then
				Fx.onShake(12, 0.45)
			end
			each(0.05)
		end })
		Fx.sheet(secSh(k, false), cx - 300, cy + UG - 20, US * 0.7, 1.5, { g = true, dl = 0.15 })
		Fx.sheet(secSh(k, false), cx + 300, cy + UG - 20, US * 0.7, 1.5, { g = true, dl = 0.3 })
		for i = 0, 30 do
			task.delay(i * 0.05, function()
				Fx.parts(cx - 400 + math.random() * 800, cy - 200 + math.random() * 380, if k == "hades" or k == "cerb" then "Dark" else "Light", 2, 80, 50)
			end)
		end
	elseif k == "nocturne" then
		-- 真夜中の贈り物：巨大な黒い袋が口を開けて、敵ごとに爆発
		Fx.sheet(secSh(k, false), cx, cy + UG, US + 10, 1.3, { g = true, at = 0.6, cb = function()
			each(0.04)
		end })
	else
		-- 聖夜の再誕：不死鳥が仲間の上に舞い上がり、炎の雨が敵に降る
		Fx.sheet(secSh(k, false), mx, cy + UG, US, 1.3, { g = true, at = 0.5, cb = function()
			each(0.06)
		end })
		for _, a in allies or {} do
			Fx.sheet("buff", a.x, a.y + 6, 110, 0.76, { g = true, dl = 0.4 })
		end
	end
end

function Fx.hasSheet(name: string): boolean
	return SHEETS[name] ~= nil and FXAT[name .. "_0"] ~= nil
end

-- 画面の UI の中に連番シートを置く（孵化の演出など）。frame(i)＝そのコマを出す、play(from, to, 秒, 消す?)、loop(秒)
function Fx.sheetUI(name: string, parent: Instance, cx: number, cy: number, sz: number, z: number?, ground: boolean?)
	local S = SHEETS[name]
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.ResampleMode = Enum.ResamplerMode.Pixelated
	l.Size = UDim2.fromOffset(sz, sz)
	l.AnchorPoint = Vector2.new(0.5, if ground and S then S.b else 0.5)
	l.Position = UDim2.fromOffset(cx, cy)
	l.ZIndex = z or 2
	l.ImageTransparency = 1
	l.Parent = parent
	local o: any = { l = l, n = if S then S.n else 0, keepAlpha = false }
	function o.frame(i: number)
		local r = FXAT[name .. "_" .. i]
		if r then
			l.Image = "rbxassetid://" .. FXIDS[r[1]]
			l.ImageRectOffset = Vector2.new(r[2], r[3])
			l.ImageRectSize = Vector2.new(r[4], r[5])
			if not o.keepAlpha then
				l.ImageTransparency = 0
			end
		end
	end
	local token = 0
	function o.play(from: number, to: number, dur: number, destroy: boolean?)
		token += 1
		local my = token
		task.spawn(function()
			local t0 = os.clock()
			while l.Parent and my == token do
				local p = (os.clock() - t0) / dur
				if p >= 1 then
					break
				end
				o.frame(math.min(to - 1, from + math.floor(p * (to - from))))
				task.wait()
			end
			if my == token then
				if destroy then
					l:Destroy()
				elseif l.Parent then
					o.frame(to - 1)
				end
			end
		end)
	end
	function o.loop(dur: number)
		token += 1
		local my = token
		task.spawn(function()
			local t0 = os.clock()
			while l.Parent and my == token do
				o.frame(math.floor(((os.clock() - t0) / dur % 1) * o.n))
				task.wait()
			end
		end)
	end
	return o
end

-- ガチャ用：そのキャラの奥義を画面（UI）の上で豪快に見せる。parent は 720×400 の舞台。長さ（秒）を返す
function Fx.ultShow(k: string?, el: string?, parent: Instance, pts0: { { number } }?, cx0: number?): number
	local e = if el and C3[el] then el else "Light"
	local pts = pts0 or { { 200, 250 }, { 520, 240 }, { 300, 320 }, { 440, 330 }, { 360, 200 } }
	local cx = cx0 or 360
	if k then
		local a = Fx.sheetUI(secSh(k, false), parent, cx, 330, 560, 6, true)
		a.play(0, math.max(1, a.n), 1.6, true)
		task.delay(0.8, function()
			for i, p in pts do
				task.delay((i - 1) * 0.08, function()
					if parent.Parent then
						local a = Fx.sheetUI(secSh(k, true), parent, p[1], p[2], 200, 7)
						a.play(0, math.max(1, a.n), 0.6, true)
					end
				end)
			end
		end)
		return 2.2
	end
	local nm = "ult_" .. string.lower(e)
	local a = Fx.sheetUI(nm, parent, cx, 330, 460, 6, true)
	a.play(0, math.max(1, a.n), 1.2, true)
	for i, p in pts do
		task.delay(0.15 + (i - 1) * 0.12, function()
			if parent.Parent then
				local a = Fx.sheetUI(nm, parent, p[1], p[2] + 60, 220, 7, true)
				a.play(0, math.max(1, a.n), 0.9, true)
			end
		end)
	end
	return 2.0
end

-- 水が画面を飲みこむ（ルリアの奥義）：下から波が一気にせり上がって画面をうめ、泡が上り、引いていく
function Fx.flood(delay: number, view: Frame, shake: (number, number) -> ())
	task.delay(delay, function()
		local vs = view.AbsoluteSize
		local W2, H2 = vs.X, vs.Y
		local box = UI.frame({ Name = "Flood", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 35, Parent = view })
		-- 大波の絵（Fx/ruria_wave：上 25% が波のふち）。画面より少し広くして左右にゆらす。絵の下は同じ色でうめる
		local IW = W2 * 1.2
		local IH = IW * 506 / 1024
		local water = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(IW, IH + H2), Position = UDim2.fromOffset(-W2 * 0.1, H2 + 20), ZIndex = 35, Parent = box })
		local ok = pcall(function()
			local img = Sprite.new("Fx/ruria_wave")
			img.Size = UDim2.fromOffset(IW, IH)
			img.ImageTransparency = 0.15
			img.ZIndex = 36
			img.Parent = water
		end)
		local under = UI.frame({ BackgroundColor3 = Color3.fromRGB(12, 52, 120), BackgroundTransparency = 0.15, Size = UDim2.new(1, 0, 1, -IH + 2), Position = UDim2.fromOffset(0, IH - 2), ZIndex = 35, Parent = water })
		if not ok then
			under.Size = UDim2.fromScale(1, 1)
			under.Position = UDim2.fromOffset(0, 0)
		end
		-- せり上がる：波頭（絵の上から 8% あたり）が画面の上から 4% の所に見えるところまで（前は絵の上 32% が画面の外に出て、波頭が見えなかった）
		local topY = H2 * 0.04 - IH * 0.08
		UI.tween(water, 0.5, { Position = UDim2.fromOffset(-W2 * 0.1, topY) })
		task.spawn(function()
			local t0 = os.clock()
			while box.Parent and os.clock() - t0 < 2.4 do
				local t = os.clock() - t0
				water.Position = UDim2.fromOffset(-W2 * 0.1 + math.sin(t * 3) * W2 * 0.05, water.Position.Y.Offset)
				task.wait()
			end
		end)
		shake(10, 0.4)
		if Fx.onSfx then
			Fx.onSfx("boom")
		end
		-- 泡が上っていく
		for _ = 1, 26 do
			task.delay(0.3 + math.random() * 0.9, function()
				if not box.Parent then
					return
				end
				local sz = math.random(8, 24)
				local x = math.random(0, W2)
				local bb = UI.frame({ BackgroundColor3 = Color3.fromRGB(230, 252, 255), BackgroundTransparency = 0.5, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz, sz), Position = UDim2.fromOffset(x, H2 + 20), ZIndex = 37, Parent = box })
				UI.corner(bb, 999)
				UI.stroke(bb, Color3.new(1, 1, 1), 1.5, 0.2)
				UI.tween(bb, 0.9 + math.random() * 0.5, { Position = UDim2.fromOffset(x + math.random(-30, 30), -30) })
			end)
		end
		-- 引いていく（下へ流れ落ちる）
		task.delay(1.3, function()
			UI.tween(water, 0.7, { Position = UDim2.fromOffset(water.Position.X.Offset, H2 + 40) })
		end)
		task.delay(2.2, function()
			box:Destroy()
		end)
	end)
end

--------------------------------------------------------------------------------
-- レイド限定キャラの奥義：そのキャラのもとになったレイドボスが、画面の下から上半身だけせり上がってきて大技を放つ。
-- 流れ：暗転と地鳴り → 黒いシルエットがせり上がる → 色が入って目が光り咆哮（名前が出る）→ ボスごとの大技 → 画面中の敵に連鎖ヒット → ボスが沈む
-- k＝"sun" などのボスの名前、list＝画面の敵、cx,cy＝画面の真ん中（ワールド座標）
local RDU = {
	sun = { col = Color3.fromRGB(255, 214, 90), deep = Color3.fromRGB(90, 40, 0), el = "Light", n = "太陽の神獣ソルレオン" },
	moon = { col = Color3.fromRGB(170, 100, 255), deep = Color3.fromRGB(10, 0, 24), el = "Dark", n = "月蝕の魔竜エクリプス" },
	lava = { col = Color3.fromRGB(255, 110, 30), deep = Color3.fromRGB(50, 8, 0), el = "Fire", n = "溶岩の巨人ヴォルカノス" },
	sea = { col = Color3.fromRGB(90, 210, 255), deep = Color3.fromRGB(0, 20, 60), el = "Water", n = "深海の大海獣リヴァイアス" },
	tree = { col = Color3.fromRGB(140, 230, 90), deep = Color3.fromRGB(8, 34, 6), el = "Grass", n = "森の古代樹ユグドラ" },
	gold = { col = Color3.fromRGB(255, 200, 60), deep = Color3.fromRGB(60, 34, 0), el = "Light", n = "黄金竜ファフニール" },
}
local function sh(a: number, t: number)
	if Fx.onShake then
		Fx.onShake(a, t)
	end
end
-- 舞台（画面）に描きおこしのシートを出す
local function stageSheet(stage: Instance, name: string, x: number, y: number, sz: number, dur: number, z: number, dl: number?)
	task.delay(dl or 0, function()
		if not stage.Parent or not Fx.hasSheet(name) then
			return
		end
		local o = Fx.sheetUI(name, stage, x, y, sz, z)
		o.play(0, o.n, dur, true)
	end)
end
-- 舞台に属性の粒（描きおこしの Fx/pt_<属性>）をまく
local function stageParts(stage: Instance, el: string, x: number, y: number, n: number, pw: number, up: number, z: number)
	for _ = 1, n do
		local s = if math.random() < 0.3 then 14 else 10
		local p = img("Fx/pt_" .. el, stage, s, s, z)
		p.Position = UDim2.fromOffset(x, y)
		local a = math.random() * math.pi * 2
		local d = pw * (0.4 + math.random() * 0.6)
		local tx, ty = x + math.cos(a) * d, y + math.sin(a) * d * 0.6 - up
		run(0.7, p, function(t)
			local q = t / 0.7
			local e = 1 - (1 - q) * (1 - q)
			p.Position = UDim2.fromOffset(x + (tx - x) * e, y + (ty - y) * e)
			p.ImageTransparency = q
		end)
	end
end

-- レイド限定キャラの奥義：ボスの魂が画面の下からのぼってきて、はじけた光の中に半透明のボスの姿（上半身）が宿る。
-- 咆哮して名前が出たあと、ボスは光になって消え、そこから描きおこしのシートで大技 → 最後に敵ごとのヒット（ダメージの数字はそのあとにサーバーから届く）
-- k＝"sun" などのボスの名前、list＝画面の敵、cx,cy＝画面の真ん中（ワールド座標）
function Fx.raidUlt(k: string, list, cx: number, cy: number, onHit: ((any) -> ())?, view: Instance?)
	local D = RDU[k]
	if not D or not screen then
		return
	end
	local el = D.el
	local root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, ClipsDescendants = true, Parent = screen })
	local dim = UI.frame({ BackgroundColor3 = D.deep, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = root }) -- 津波（ZIndex 35）は暗転の上・ボスの下
	local dg = Instance.new("UIGradient")
	dg.Rotation = 90
	dg.Color = ColorSequence.new(Color3.new(0, 0, 0), D.deep)
	dg.Parent = dim
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(960, 540), ZIndex = 41, Parent = root })
	local sc = scaleOf(stage)
	sc.Scale = math.max(0.3, root.AbsoluteSize.Y / 540)
	local A = 2.3 -- ボスが消えて大技がはじまる
	local TOT = A + 2.6
	run(TOT, root, function(t)
		dim.BackgroundTransparency = 1 - kf(t, { { 0, 0 }, { 0.3, 0.68 }, { TOT - 0.5, 0.68 }, { TOT, 0 } })
	end)

	-- ① ボスの魂：画面の下からゆらゆらのぼり、大きくなって光る
	local SY = 250 -- 魂がはじける高さ
	local soul = img("Icon/soul_" .. k, stage, 48, 48, 46)
	soul.ResampleMode = Enum.ResamplerMode.Pixelated
	stageSheet(stage, "secret_omen", 480, SY, 360, 0.9, 43, 0.25)
	run(0.95, soul, function(t)
		local y = kf(t, { { 0, 580 }, { 0.7, SY } })
		local s = kf(t, { { 0, 48 }, { 0.6, 96 }, { 0.85, 150 } })
		soul.Position = UDim2.fromOffset(480 + math.sin(t * 9) * 14 * (1 - t), y)
		soul.Size = UDim2.fromOffset(s, s)
		soul.ImageTransparency = kf(t, { { 0, 0 }, { 0.8, 0 }, { 0.95, 1 } })
	end)
	for i = 0, 8 do
		task.delay(i * 0.08, function()
			stageParts(stage, el, 480, kf(i * 0.08, { { 0, 580 }, { 0.7, SY } }), 2, 30, 30, 45)
		end)
	end
	sh(3, 0.8)

	-- ② 魂がはじけて、半透明のボスが宿る（下半身は画面の外＋下のふちは消していく）
	task.delay(0.85, function()
		stageSheet(stage, "secret_burst", 480, SY, 560, 0.7, 47)
		stageParts(stage, el, 480, SY, 24, 260, 40, 47)
		sh(8, 0.3)
	end)
	local _, iw, ih = Sprite.content("Raid/" .. k)
	iw, ih = math.max(iw or 1, 1), math.max(ih or 1, 1)
	local BH = 520
	local BW = BH * iw / ih
	if BW > 760 then
		BW, BH = 760, 760 * ih / iw
	end
	local topY = 30 -- 頭が画面の上のほうに来る。腰から下は画面の外
	local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(480, topY + 40), Size = UDim2.fromOffset(BW, BH), ZIndex = 44, Parent = stage })
	local hs = scaleOf(holder)
	local function bossImg(z: number): ImageLabel
		local b = Sprite.new("Raid/" .. k)
		b.Size = UDim2.fromScale(1, 1)
		b.ZIndex = z
		b.ImageTransparency = 1
		b.Parent = holder
		-- 下のふちは消していく（魂の姿なので足もとはぼんやり）
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.62, 0), NumberSequenceKeypoint.new(0.9, 1), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = b
		return b
	end
	local glow = bossImg(44) -- うしろの光る姿（属性の色）
	glow.ImageColor3 = D.col
	local boss = bossImg(45) -- すけた本体
	boss.ImageColor3 = Color3.new(1, 1, 1):Lerp(D.col, 0.25)
	run(A, holder, function(t)
		-- 宿る（下からふわっと）→ 咆哮（ぐっと大きく）→ 光になって消える（上へ抜けて大きくなる）
		local y = kf(t, { { 0, topY + 60 }, { 0.85, topY + 60 }, { 1.3, topY }, { 1.95, topY }, { 2.3, topY - 40 } })
		holder.Position = UDim2.fromOffset(480 + math.sin(t * 3) * 6, y + math.sin(t * 4.5) * 5)
		hs.Scale = kf(t, { { 0, 0.92 }, { 0.85, 0.92 }, { 1.3, 1 }, { 1.45, 1.06 }, { 1.65, 1.02 }, { 1.95, 1.02 }, { 2.3, 1.2 } })
		boss.ImageTransparency = kf(t, { { 0, 1 }, { 0.85, 1 }, { 1.25, 0.3 }, { 1.95, 0.3 }, { 2.25, 1 } })
		-- うしろの光はゆらめく（魂の炎）
		local pulse = 0.5 + 0.15 * math.sin(t * 14)
		glow.ImageTransparency = kf(t, { { 0, 1 }, { 0.85, 1 }, { 1.0, 0.1 }, { 1.3, pulse }, { 1.9, pulse }, { 2.05, 0 }, { 2.3, 1 } })
		glow.Size = UDim2.fromScale(1.04 + 0.02 * math.sin(t * 10), 1.04 + 0.02 * math.sin(t * 10))
		glow.Position = UDim2.fromScale(-0.02, -0.02)
	end)
	-- 魂のまわりにのぼる粒
	for i = 0, 18 do
		task.delay(0.9 + i * 0.06, function()
			stageParts(stage, el, 480 + (math.random() - 0.5) * BW * 0.8, topY + BH * (0.3 + math.random() * 0.4), 1, 20, 90, 46)
		end)
	end

	-- ③ 咆哮：ゆれ・名前
	task.delay(1.35, function()
		sh(14, 0.5)
		if Fx.onSfx then
			Fx.onSfx("boom")
		end
		stageSheet(stage, "ult_" .. string.lower(el), 480, topY + BH * 0.35, 420, 0.8, 43)
		local nm = UI.text({ Text = D.n, TextSize = 34, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(480, 500), Size = UDim2.fromOffset(900, 44), ZIndex = 49, Parent = stage })
		local st = Instance.new("UIStroke")
		st.Color = D.deep
		st.Thickness = 4
		st.Parent = nm
		local ns = scaleOf(nm)
		run(1.0, nm, function(t)
			ns.Scale = kf(t, { { 0, 2.2 }, { 0.12, 0.95 }, { 0.2, 1 }, { 1.0, 1.04 } })
			nm.TextTransparency = kf(t, { { 0, 1 }, { 0.1, 0 }, { 0.8, 0 }, { 1.0, 1 } })
			st.Transparency = nm.TextTransparency
		end)
	end)
	-- ④ 光になって消える
	task.delay(2.0, function()
		stageSheet(stage, "secret_burst", 480, topY + BH * 0.4, 640, 0.6, 47)
		sh(10, 0.3)
	end)

	-- ⑤ 大技（描きおこしのシートだけで）。敵ごとのヒットは最後
	local function hitAll(gap: number, sz: number)
		for i, en in list do
			task.delay((i - 1) * gap, function()
				Fx.sheet(secSh("rd_" .. k, false), en.x, en.y + 8, sz, 0.8, { g = true, fade = k == "tree" })
				Fx.sheet(secSh("rd_" .. k, true), en.x, en.y - 10, sz * 0.7, 0.55)
				Fx.parts(en.x, en.y - 24, el, 10, 90, 60)
				if onHit then
					onHit(en)
				end
			end)
		end
	end
	local function wparts(n: number, dur: number)
		for i = 0, n do
			task.delay(A + i * dur / n, function()
				Fx.parts(cx - 400 + math.random() * 800, cy - 220 + math.random() * 400, el, 2, 90, 60)
			end)
		end
	end
	local ULT, WZ = secSh("rd_" .. k, false), secSh("rd_" .. k, true)
	task.delay(A, function()
		sh(12, 0.8)
		if k == "sun" then
			-- 太陽の神獣：画面のまん中に巨大な太陽の爆発（獅子の顔）、左右にも少しおくれて
			stageSheet(stage, ULT, 480, 270, 620, 1.5, 46)
			stageSheet(stage, ULT, 200, 300, 380, 1.4, 45, 0.2)
			stageSheet(stage, ULT, 760, 300, 380, 1.4, 45, 0.35)
			task.delay(0.8, function()
				hitAll(0.03, 230)
			end)
		elseif k == "moon" then
			-- 月蝕：空に黒い太陽（魔法陣→渦→一点に縮む→爆発）
			stageSheet(stage, ULT, 480, 250, 560, 1.7, 46)
			task.delay(1.15, function()
				sh(16, 0.6)
				hitAll(0.02, 240)
			end)
		elseif k == "lava" then
			-- 溶岩：画面の横いっぱいに地割れから噴火が次々と。溶岩弾が降る
			for i = 0, 6 do
				stageSheet(stage, ULT, 80 + i * 133, 380 + (i % 2) * 40, 360, 1.3, 45 + (i % 2), i * 0.08)
			end
			for i = 1, math.min(#list, 8) do
				local en = list[i]
				task.delay(0.3 + i * 0.1, function()
					Fx.meteor(en.x, en.y - 10, 0.4, 0.7, function()
						Fx.sheet(WZ, en.x, en.y, 150, 0.5)
						sh(5, 0.12)
					end)
				end)
			end
			task.delay(0.9, function()
				sh(18, 0.6)
				hitAll(0.04, 240)
			end)
		elseif k == "sea" then
			-- 深海：描きおこしの大津波を左右からまん中へ（画面全体をぬりつぶす水はやめた）
			-- 絵の下は画面の下にぴったりつける（波が宙に浮かないように。舞台 540 の下＝画面の下）
			stageSheet(stage, ULT, 200, 540 - 210 + 8, 420, 1.5, 45, 0)
			stageSheet(stage, ULT, 760, 540 - 210 + 8, 420, 1.5, 45, 0.12)
			stageSheet(stage, ULT, 480, 540 - 310 + 8, 620, 1.6, 46, 0.3)
			task.delay(0.35, function()
				sh(10, 0.5)
			end)
			task.delay(1.0, function()
				hitAll(0.04, 240)
			end)
		elseif k == "tree" then
			-- 古代樹：画面の左から右へ大樹が次々と生え、光の花が咲く
			for i = 0, 5 do
				stageSheet(stage, ULT, 100 + i * 152, 540 - 190 + 6 - (i % 2) * 30, 380, 1.5, 45 + (i % 2), i * 0.1)
			end
			task.delay(1.0, function()
				sh(14, 0.5)
				hitAll(0.03, 230)
			end)
		elseif k == "gold" then
			-- 黄金竜：まん中に財宝ブレスの大爆発、空から金貨の雨
			stageSheet(stage, ULT, 480, 270, 640, 1.6, 46)
			Fx.coinRain(cx, cy, 60, 1.8)
			task.delay(0.8, function()
				hitAll(0.03, 230)
			end)
		end
	end)
	wparts(50, 2.0)
	return TOT
end


--------------------------------------------------------------------------------
-- 限定キャラのまわりにうかぶ飾り（ふだんから）：ハデス＝青い魂、アリス＝光
-- ・からだのまわりを数個がぐるぐる回る（奥にいる間はキャラのうしろ・小さく薄く）
-- ・足もとからも小さいのが次々にのぼる
-- back/front＝うしろ・前に置く親（同じ座標）。cx,cy＝回る中心、rx,ry＝回る半径、k＝大きさの倍率
Fx.ORN = { mk_hades = "soul", og_alice = "light", mk_cerberus = "soul", og_cinderella = "light" }
function Fx.ornament(back: GuiObject, front: GuiObject, zBack: number, zFront: number, kind: string, cx: number, cy: number, rx: number, ry: number, k: number)
	local soul = kind == "soul"
	local name = if soul then "Fx/orn_soul" else "Fx/orn_light"
	local ratio = if soul then 22 / 16 else 1
	local N = if soul then 4 else 5
	-- うしろのぼんやりした光（外側の大きくうすい輪＋内側の小さくこい輪）
	local gcol = if soul then Color3.fromRGB(90, 175, 255) else Color3.fromRGB(255, 228, 140)
	local function glow(): Frame
		local h = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5) })
		for gi, q in { { 1, 0.8 }, { 0.55, 0.62 } } do
			local d = UI.frame({ Name = "G" .. gi, BackgroundColor3 = gcol, BackgroundTransparency = q[2], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(q[1], q[1]), Parent = h })
			UI.corner(d, 999)
		end
		return h
	end
	local orb = {}
	for i = 1, N do
		local g = glow()
		g.Parent = front
		local o = Sprite.new(name)
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Parent = front
		table.insert(orb, { o = o, g = g, a = (i - 1) / N * math.pi * 2, sp = (if soul then 1.5 else 2.1) * (0.9 + math.random() * 0.2), ph = math.random() * 6 })
	end
	local RS = game:GetService("RunService")
	task.spawn(function()
		local t, emit = 0, 0
		while front.Parent and back.Parent do
			local dt = RS.Heartbeat:Wait()
			t += dt
			local vis = front.Visible
			for _, b in orb do
				local o = b.o
				o.Visible = vis
				b.a += b.sp * dt
				local depth = math.sin(b.a) -- 1＝手前、-1＝奥
				local x = cx + math.cos(b.a) * rx
				local y = cy + depth * ry + math.sin(t * 2.3 + b.ph) * 4 * k
				local sc = 0.78 + 0.32 * (depth + 1) / 2
				local fl = if soul then 1 + 0.12 * math.sin(t * 11 + b.ph) else 0.7 + 0.5 * math.abs(math.sin(t * 6 + b.ph))
				local bw = (if soul then 15 else 12) * k * sc * fl
				o.Size = UDim2.fromOffset(bw, bw * ratio)
				o.Position = UDim2.fromOffset(x, y)
				local behind = depth < 0
				local par = if behind then back else front
				local g = b.g
				if o.Parent ~= par then
					g.Parent = par
					o.Parent = nil
					o.Parent = par -- 光より後に入れて、光の上に絵が出るように
				end
				o.ZIndex = if behind then zBack else zFront
				g.ZIndex = o.ZIndex
				g.Visible = vis
				-- 光は絵の2.6倍。ゆっくり明るくなったり暗くなったり
				local gs = bw * 2.6 * (1 + 0.12 * math.sin(t * 4 + b.ph))
				g.Size = UDim2.fromOffset(gs, gs)
				g.Position = UDim2.fromOffset(x, y)
				local dim = (if behind then 0.12 else 0) + 0.06 * math.sin(t * 5 + b.ph)
				local ga: any = g
				ga.G1.BackgroundTransparency = 0.8 + dim
				ga.G2.BackgroundTransparency = 0.6 + dim
				o.ImageTransparency = if behind then 0.45 else 0.05
				if not soul then
					o.Rotation = (t * 60 + b.ph * 30) % 90
				end
			end
			-- 足もとからのぼる小さい飾り
			emit -= dt
			if vis and emit <= 0 then
				emit = if soul then 0.28 else 0.2
				local o = Sprite.new(name)
				o.AnchorPoint = Vector2.new(0.5, 0.5)
				local bw = (if soul then 8 else 7) * k * (0.7 + math.random() * 0.6)
				o.Size = UDim2.fromOffset(bw, bw * ratio)
				local px = cx + (math.random() - 0.5) * rx * 1.4
				local py = cy + ry + (math.random() * 0.5) * ry * 2
				o.Position = UDim2.fromOffset(px, py)
				o.ZIndex = zFront
				o.ImageTransparency = 1
				o.Parent = front
				local dur = if soul then 1.5 else 1.0
				local rise = (if soul then 46 else 30) * k
				local sw = math.random() * 6
				task.spawn(function()
					local u = 0
					while u < dur and o.Parent do
						u += RS.Heartbeat:Wait()
						local p = math.min(1, u / dur)
						local al = if p < 0.2 then p / 0.2 elseif p > 0.6 then (1 - p) / 0.4 else 1
						o.Position = UDim2.fromOffset(px + math.sin(u * 4 + sw) * 3 * k, py - rise * p)
						o.ImageTransparency = 1 - al * (if soul then 0.75 else 0.9)
					end
					o:Destroy()
				end)
			end
		end
		for _, b in orb do
			b.o:Destroy()
			b.g:Destroy()
		end
	end)
end


-- ガチャ限定キャラの奥義前の演出（レイド限定キャラと同じ流れ）：
-- 光の玉が下からのぼってはじけ、半透明に光るそのキャラの全身が大きく現れて咆哮 → 光になって消える。戻り値＝大技までの秒数
local PRE = {
	og_alice = { col = Color3.fromRGB(255, 214, 240), deep = Color3.fromRGB(70, 20, 60), orb = "Fx/orn_light", pre = "pre_alice" },
	mk_hades = { col = Color3.fromRGB(110, 170, 255), deep = Color3.fromRGB(14, 4, 34), orb = "Fx/orn_soul", pre = "pre_hades" },
	sr_volkaiser = { col = Color3.fromRGB(255, 120, 40), deep = Color3.fromRGB(60, 8, 0), orb = "Fx/pt_Fire", pre = "pre_volk" },
	og_cinderella = { col = Color3.fromRGB(190, 235, 255), deep = Color3.fromRGB(10, 26, 70), orb = "Fx/orn_light", pre = "pre_cind" },
	mk_cerberus = { col = Color3.fromRGB(200, 90, 255), deep = Color3.fromRGB(30, 0, 30), orb = "Fx/orn_soul", pre = "pre_cerb" },
}
Fx.PRE = PRE
function Fx.monUlt(mk: string, el: string, name: string): number
	local D = PRE[mk]
	if not D or not screen then
		return 0
	end
	local A = 2.3
	local TOT = A + 0.5
	local root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, ClipsDescendants = true, Parent = screen })
	local dim = UI.frame({ BackgroundColor3 = D.deep, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = root })
	local dg = Instance.new("UIGradient")
	dg.Rotation = 90
	dg.Color = ColorSequence.new(Color3.new(0, 0, 0), D.deep)
	dg.Parent = dim
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(960, 540), ZIndex = 41, Parent = root })
	local sc = scaleOf(stage)
	sc.Scale = math.max(0.3, root.AbsoluteSize.Y / 540)
	run(TOT, root, function(t)
		dim.BackgroundTransparency = 1 - kf(t, { { 0, 0 }, { 0.3, 0.68 }, { A - 0.1, 0.68 }, { TOT, 0 } })
	end)

	-- ① 光の玉がのぼる
	local SY = 260
	local orb = img(D.orb, stage, 40, 40, 46)
	orb.ResampleMode = Enum.ResamplerMode.Pixelated
	stageSheet(stage, "secret_omen", 480, SY, 360, 0.9, 43, 0.25)
	run(0.95, orb, function(t)
		local y = kf(t, { { 0, 580 }, { 0.7, SY } })
		local s = kf(t, { { 0, 40 }, { 0.6, 80 }, { 0.85, 130 } })
		orb.Position = UDim2.fromOffset(480 + math.sin(t * 9) * 14 * (1 - t), y)
		orb.Size = UDim2.fromOffset(s, s)
		orb.ImageTransparency = kf(t, { { 0, 0 }, { 0.8, 0 }, { 0.95, 1 } })
	end)
	for i = 0, 8 do
		task.delay(i * 0.08, function()
			stageParts(stage, el, 480, kf(i * 0.08, { { 0, 580 }, { 0.7, SY } }), 2, 30, 30, 45)
		end)
	end
	sh(3, 0.8)

	-- ② はじけて、半透明のキャラが大きく現れる
	task.delay(0.85, function()
		stageSheet(stage, "secret_burst", 480, SY, 560, 0.7, 47)
		stageParts(stage, el, 480, SY, 24, 260, 40, 47)
		sh(8, 0.3)
	end)
	-- 描きおこしの登場の絵（Raid/pre_<名前>・上半身）があれば、レイドのボスと同じ大きさで。なければ全身の絵
	local big = D.pre and Sprite.rectOf("Raid/" .. D.pre)
	local id = if big then "Raid/" .. D.pre elseif Sprite.rectOf("MonHD/" .. mk) then "MonHD/" .. mk else "Mon/" .. mk
	local BH, BW, topY = 470, 470, 20
	if big then
		local _, iw, ih = Sprite.content(id)
		iw, ih = math.max(iw or 1, 1), math.max(ih or 1, 1)
		BH, topY = 540, 30
		BW = BH * iw / ih
		if BW > 760 then
			BW, BH = 760, 760 * ih / iw
		end
	end
	local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(480, topY + 40), Size = UDim2.fromOffset(BW, BH), ZIndex = 44, Parent = stage })
	local hs = scaleOf(holder)
	local function monImg(z: number): ImageLabel
		local b = Sprite.new(id)
		b.Size = UDim2.fromScale(1, 1)
		b.ZIndex = z
		b.ImageTransparency = 1
		if not big then
			b.ResampleMode = Enum.ResamplerMode.Pixelated
		end
		b.Parent = holder
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = if big
			then NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.62, 0), NumberSequenceKeypoint.new(0.9, 1), NumberSequenceKeypoint.new(1, 1) })
			else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 0.85) })
		g.Parent = b
		return b
	end
	local glow = monImg(44)
	glow.ImageColor3 = D.col
	local mon = monImg(45)
	mon.ImageColor3 = Color3.new(1, 1, 1):Lerp(D.col, if big then 0.25 else 0.2)
	run(A, holder, function(t)
		local y = kf(t, { { 0, topY + 60 }, { 0.85, topY + 60 }, { 1.3, topY }, { 1.95, topY }, { 2.3, topY - 40 } })
		holder.Position = UDim2.fromOffset(480 + math.sin(t * 3) * 6, y + math.sin(t * 4.5) * 5)
		hs.Scale = kf(t, { { 0, 0.92 }, { 0.85, 0.92 }, { 1.3, 1 }, { 1.45, 1.06 }, { 1.65, 1.02 }, { 1.95, 1.02 }, { 2.3, 1.2 } })
		mon.ImageTransparency = kf(t, { { 0, 1 }, { 0.85, 1 }, { 1.25, 0.15 }, { 1.95, 0.15 }, { 2.25, 1 } })
		local pulse = 0.5 + 0.15 * math.sin(t * 14)
		glow.ImageTransparency = kf(t, { { 0, 1 }, { 0.85, 1 }, { 1.0, 0.1 }, { 1.3, pulse }, { 1.9, pulse }, { 2.05, 0 }, { 2.3, 1 } })
		local gs = 1.06 + 0.02 * math.sin(t * 10)
		glow.Size = UDim2.fromScale(gs, gs)
		glow.Position = UDim2.fromScale((1 - gs) / 2, (1 - gs) / 2)
	end)
	for i = 0, 18 do
		task.delay(0.9 + i * 0.06, function()
			stageParts(stage, el, 480 + (math.random() - 0.5) * BW * 0.8, topY + BH * (0.3 + math.random() * 0.5), 1, 20, 90, 46)
		end)
	end

	-- ③ 咆哮：ゆれ・名前
	task.delay(1.35, function()
		sh(14, 0.5)
		if Fx.onSfx then
			Fx.onSfx("boom")
		end
		stageSheet(stage, "ult_" .. string.lower(el), 480, topY + BH * 0.4, 420, 0.8, 43)
		local nm = UI.text({ Text = name, TextSize = 34, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(480, 500), Size = UDim2.fromOffset(900, 44), ZIndex = 49, Parent = stage })
		local st = Instance.new("UIStroke")
		st.Color = D.deep
		st.Thickness = 4
		st.Parent = nm
		local ns = scaleOf(nm)
		run(1.0, nm, function(t)
			ns.Scale = kf(t, { { 0, 2.2 }, { 0.12, 0.95 }, { 0.2, 1 }, { 1.0, 1.04 } })
			nm.TextTransparency = kf(t, { { 0, 1 }, { 0.1, 0 }, { 0.8, 0 }, { 1.0, 1 } })
			st.Transparency = nm.TextTransparency
		end)
	end)
	-- ④ 光になって消える
	task.delay(2.0, function()
		stageSheet(stage, "secret_burst", 480, topY + BH * 0.45, 640, 0.6, 47)
		sh(10, 0.3)
	end)
	return A
end

return Fx
