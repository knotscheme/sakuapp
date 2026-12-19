--!strict
-- 背面パネルの 大きな モニター演出（各プレイヤーの 画面側で 動かす）
-- ふだん：みんなの回収数・大なだれゲージ・協力ミッション・お知らせ
-- 演出：もうすぐ大なだれ / 大なだれ / カットイン / ミッションクリア / コンボ
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Mon = {}

local NAVY = Color3.fromRGB(38, 30, 84)
local GOLD = Color3.fromRGB(255, 196, 48)
local CREAM = Color3.fromRGB(255, 246, 225)
local PINK = Color3.fromRGB(255, 92, 168)
local CYAN = Color3.fromRGB(70, 220, 255)
local FONT = Enum.Font.FredokaOne
local JFONT = Enum.Font.GothamBlack
local CW, CH = 1150, 300 -- モニターの 画面の 大きさ（ピクセル）

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 180, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 110, 255)),
})

local function tw(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local function fr(parent: Instance, size: UDim2, pos: UDim2, col: Color3, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = col
	f.BorderSizePixel = 0
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	return f
end

local function corner(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function tx(parent: Instance, text: string, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?, font: Enum.Font?, strokeTh: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Text = text
	l.TextSize = ts
	l.TextColor3 = col or CREAM
	l.Font = font or JFONT
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = strokeTh or math.max(2, ts / 10)
	s.Color = NAVY
	s.Parent = l
	return l
end

local function fmt(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

export type Ctx = {
	root: Instance,
	ev: RemoteEvent,
	Cfg: any,
	Img: any,
	sfx: (string, number?, number?) -> (),
}

function Mon.start(ctx: Ctx)
	local root, Cfg, Img, sfx = ctx.root, ctx.Cfg, ctx.Img, ctx.sfx
	local part = root:WaitForChild("Monitor", 30) :: BasePart?
	if not part then
		return
	end
	local sg = Instance.new("SurfaceGui")
	sg.Name = "MonitorGui"
	sg.Adornee = part
	sg.Face = Enum.NormalId.Back
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(CW, CH)
	sg.LightInfluence = 0
	sg.Brightness = 1.3
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- ゆれ用の 入れもの
	local screen = fr(sg, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(12, 8, 32))
	screen.ClipsDescendants = true
	local bgG = Instance.new("UIGradient")
	bgG.Color = ColorSequence.new(Color3.fromRGB(60, 36, 140), Color3.fromRGB(14, 8, 40))
	bgG.Rotation = 90
	bgG.Parent = screen

	-- 流れる しま模様
	local stripes: { Frame } = {}
	for i = 1, 14 do
		local s = fr(screen, UDim2.fromOffset(34, CH * 2), UDim2.fromOffset((i - 1) * 100, -CH / 2), Color3.new(1, 1, 1))
		s.BackgroundTransparency = 0.93
		s.Rotation = 25
		table.insert(stripes, s)
	end
	-- キラキラ
	local sparks: { ImageLabel } = {}
	for _ = 1, 16 do
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Image = Img.fxSpark
		i.Size = UDim2.fromOffset(28, 28)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromOffset(math.random(0, CW), math.random(0, CH))
		i.ImageTransparency = 1
		i.Parent = screen
		table.insert(sparks, i)
	end

	-- ===== ふだんの 画面 =====
	local idle = fr(screen, UDim2.fromScale(1, 1), UDim2.new(), Color3.new())
	idle.BackgroundTransparency = 1

	local function box(x: number, w: number): Frame
		local b = fr(idle, UDim2.fromOffset(w, 236), UDim2.fromOffset(x, 14), Color3.fromRGB(20, 12, 54))
		b.BackgroundTransparency = 0.25
		corner(b, 22)
		local st = Instance.new("UIStroke")
		st.Color = GOLD
		st.Thickness = 4
		st.Parent = b
		return b
	end
	-- 左：みんなの回収数
	local lb = box(16, 300)
	tx(lb, "みんなで 回収", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 16), 30, CREAM)
	local totalL = tx(lb, "0", UDim2.new(1, -20, 0, 100), UDim2.fromOffset(10, 70), 84, GOLD, nil, FONT, 6)
	totalL.TextScaled = true
	tx(lb, "まい", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 178), 28, CREAM)

	-- まん中：大なだれゲージ
	local cb = box(332, 486)
	local gT = tx(cb, "大なだれゲージ", UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 14), 38, CREAM)
	local track = fr(cb, UDim2.new(1, -44, 0, 76), UDim2.fromOffset(22, 74), Color3.fromRGB(8, 4, 24))
	corner(track, 38)
	local ts = Instance.new("UIStroke")
	ts.Color = GOLD
	ts.Thickness = 5
	ts.Parent = track
	local fill = fr(track, UDim2.fromScale(0, 1), UDim2.new(), Color3.new(1, 1, 1))
	corner(fill, 38)
	local fG = Instance.new("UIGradient")
	fG.Color = ColorSequence.new(Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 232, 90))
	fG.Parent = fill
	local shine = fr(fill, UDim2.new(1, -24, 0.3, 0), UDim2.fromOffset(12, 8), Color3.new(1, 1, 1))
	shine.BackgroundTransparency = 0.6
	corner(shine, 10)
	local pctL = tx(track, "0%", UDim2.fromScale(1, 1), UDim2.new(), 46, CREAM, nil, FONT, 5)
	local comboL = tx(cb, "", UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 164), 50, PINK, nil, FONT, 5)
	local comboS = Instance.new("UIScale")
	comboS.Parent = comboL

	-- 右：協力ミッション
	local rb = box(834, 300)
	local misT = tx(rb, "ミッション 1", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 14), 30, GOLD)
	local misD = tx(rb, "みんなで 150まい 回収しよう", UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 54), 24, CREAM)
	misD.TextWrapped = true
	local mtrack = fr(rb, UDim2.new(1, -40, 0, 34), UDim2.fromOffset(20, 128), Color3.fromRGB(8, 4, 24))
	corner(mtrack, 17)
	local mfill = fr(mtrack, UDim2.fromScale(0, 1), UDim2.new(), Color3.new(1, 1, 1))
	corner(mfill, 17)
	local mG = Instance.new("UIGradient")
	mG.Color = ColorSequence.new(Color3.fromRGB(90, 230, 140), Color3.fromRGB(80, 200, 255))
	mG.Parent = mfill
	local misP = tx(rb, "0 / 150", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 172), 32, CREAM, nil, FONT)
	tx(rb, "クリアで みんなに ボーナス", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 208), 18, Color3.fromRGB(170, 230, 255))

	-- 下：お知らせの 帯（流れる文字）
	local tick = fr(screen, UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 1, -40), Color3.fromRGB(8, 4, 24))
	tick.BackgroundTransparency = 0.15
	tick.ClipsDescendants = true
	local tickL = tx(tick, "", UDim2.fromOffset(10, 40), UDim2.fromOffset(CW, 0), 26, CREAM)
	tickL.AutomaticSize = Enum.AutomaticSize.X
	tickL.TextXAlignment = Enum.TextXAlignment.Left
	local tips = {
		"★ 台を タップした 列へ コインが 飛ぶよ　長押しで れんしゃ！",
		"★ 落としたコインの 70% は 自分に、30% は みんなで 山分け",
		"★ にじ玉を 落とすと その場の みんなに ボーナス！",
		"★ ゲージが いっぱいで 大なだれ！ 空から コインが ふってくる",
		"★ 協力ミッションを クリアすると みんなに ボーナス ＆ ゲージ +20",
	}
	local queue: { string } = {}
	local tipI = 0
	local tickX = CW
	local function nextTick()
		local s = table.remove(queue, 1)
		if not s then
			tipI = tipI % #tips + 1
			s = tips[tipI]
		end
		tickL.Text = s
		tickX = CW
		tickL.TextColor3 = s:sub(1, 3) == "★" and CREAM or GOLD
	end
	nextTick()
	local function push(s: string)
		table.insert(queue, s)
		if #queue > 6 then
			table.remove(queue, 1)
		end
	end

	-- ===== 演出の 層 =====
	local fx = fr(screen, UDim2.fromScale(1, 1), UDim2.new(), Color3.new())
	fx.BackgroundTransparency = 1
	fx.ZIndex = 5

	-- もうすぐ 大なだれ
	local near = tx(fx, "もうすぐ 大なだれ…！", UDim2.fromOffset(700, 70), UDim2.new(0.5, 0, 0, 196), 52, Color3.fromRGB(255, 110, 110), Vector2.new(0.5, 0), JFONT, 6)
	near.Visible = false
	near.ZIndex = 6

	-- 大なだれ
	local fever = fr(fx, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(1, 1, 1))
	fever.Visible = false
	fever.ZIndex = 5
	local fvG = Instance.new("UIGradient")
	fvG.Color = RAINBOW
	fvG.Parent = fever
	local fvDark = fr(fever, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(20, 10, 50))
	fvDark.BackgroundTransparency = 0.45
	fvDark.ZIndex = 5
	local fvT = tx(fever, "大なだれ！", UDim2.fromOffset(800, 140), UDim2.new(0.5, 0, 0, 30), 130, GOLD, Vector2.new(0.5, 0), JFONT, 9)
	fvT.ZIndex = 8
	local fvS = Instance.new("UIScale")
	fvS.Parent = fvT
	local fvSub = tx(fever, "コイン ×2", UDim2.fromOffset(500, 60), UDim2.new(0.5, 0, 0, 170), 52, CREAM, Vector2.new(0.5, 0), JFONT, 6)
	fvSub.ZIndex = 8
	local fvCnt = tx(fever, "15", UDim2.fromOffset(200, 120), UDim2.new(1, -40, 0.5, 0), 120, CREAM, Vector2.new(1, 0.5), FONT, 8)
	fvCnt.ZIndex = 8
	local fvCntS = Instance.new("UIScale")
	fvCntS.Parent = fvCnt
	local rain: { ImageLabel } = {}
	for _ = 1, 26 do
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Image = Img.icCoin
		local sz = math.random(34, 70)
		i.Size = UDim2.fromOffset(sz, sz)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromOffset(math.random(0, CW), math.random(-CH, 0))
		i.ZIndex = 6
		i.Parent = fever
		i:SetAttribute("V", math.random(180, 360))
		table.insert(rain, i)
	end

	-- カットイン（横から 帯が 入ってくる）
	local cut = fr(fx, UDim2.new(1.2, 0, 0, 130), UDim2.new(1.1, 0, 0.5, 0), PINK, Vector2.new(0, 0.5))
	cut.Rotation = -4
	cut.ZIndex = 10
	cut.Visible = false
	local cutG = Instance.new("UIGradient")
	cutG.Color = ColorSequence.new(Color3.fromRGB(255, 120, 190), Color3.fromRGB(160, 60, 220))
	cutG.Parent = cut
	local cutIc = Instance.new("ImageLabel")
	cutIc.BackgroundTransparency = 1
	cutIc.Size = UDim2.fromOffset(150, 150)
	cutIc.Position = UDim2.new(0, 120, 0.5, 0)
	cutIc.AnchorPoint = Vector2.new(0.5, 0.5)
	cutIc.Image = Img.icCoin
	cutIc.ZIndex = 11
	cutIc.Parent = cut
	local cutT = tx(cut, "", UDim2.fromOffset(820, 70), UDim2.fromOffset(220, 12), 58, CREAM, nil, JFONT, 7)
	cutT.ZIndex = 11
	cutT.TextXAlignment = Enum.TextXAlignment.Left
	local cutS = tx(cut, "", UDim2.fromOffset(820, 40), UDim2.fromOffset(222, 80), 32, GOLD, nil, JFONT, 5)
	cutS.ZIndex = 11
	cutS.TextXAlignment = Enum.TextXAlignment.Left
	local cutQ: { { string } } = {}
	local cutBusy = false
	local function runCut()
		if cutBusy then
			return
		end
		local c = table.remove(cutQ, 1)
		if not c then
			return
		end
		cutBusy = true
		cutT.Text = c[1]
		cutS.Text = c[2]
		cutG.Color = c[3] == "bar" and ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(220, 120, 20))
			or c[3] == "mission" and ColorSequence.new(Color3.fromRGB(80, 220, 150), Color3.fromRGB(40, 140, 220))
			or ColorSequence.new(Color3.fromRGB(255, 120, 190), Color3.fromRGB(160, 60, 220))
		cut.Visible = true
		cut.Position = UDim2.new(1.1, 0, 0.5, 0)
		tw(cut, 0.28, { Position = UDim2.new(-0.1, 0, 0.5, 0) }, Enum.EasingStyle.Back)
		task.delay(1.9, function()
			tw(cut, 0.25, { Position = UDim2.new(-1.4, 0, 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.3, function()
				cut.Visible = false
				cutBusy = false
				runCut()
			end)
		end)
	end
	local function addCut(a: string, b: string, kind: string)
		if #cutQ < 3 then
			table.insert(cutQ, { a, b, kind })
		end
		runCut()
	end

	-- ミッションクリア：紙ふぶき
	local confetti: { Frame } = {}
	local confT = 0
	local function burstConfetti()
		for _, c in confetti do
			c:Destroy()
		end
		table.clear(confetti)
		for _ = 1, 40 do
			local c = fr(fx, UDim2.fromOffset(math.random(12, 22), math.random(8, 14)), UDim2.fromOffset(math.random(0, CW), math.random(-120, -10)), Color3.fromHSV(math.random(), 0.7, 1))
			c.ZIndex = 12
			c.Rotation = math.random(0, 360)
			c:SetAttribute("V", math.random(140, 260))
			c:SetAttribute("R", math.random(-300, 300))
			table.insert(confetti, c)
		end
		confT = 3
	end

	-- ===== イベント =====
	ctx.ev.OnClientEvent:Connect(function(m: any)
		if type(m) ~= "table" then
			return
		end
		if m.t == "cut" then
			if m.k == "bar" then
				addCut(m.who .. " さんの", "金の延べ棒！ 価値 ×10", "bar")
			elseif m.k == "orb" then
				addCut(m.who .. " さんの", "にじ玉！ 落ちたら みんなに ボーナス", "orb")
			end
		elseif m.t == "orb" then
			addCut("にじ玉 ボーナス！", m.who .. " さんの おかげで みんなに コイン", "orb")
		elseif m.t == "mission" then
			addCut("ミッション " .. m.n .. " クリア！", "みんなに ボーナス ＆ ゲージ +20", "mission")
			burstConfetti()
			push("◆ ミッション " .. m.n .. " クリア！ みんな ナイス！")
			sfx("sfx_hanabi", 0.6)
		elseif m.t == "cele" or m.t == "msg" then
			push("◆ " .. tostring(m.s))
		elseif m.t == "fever" then
			push("◆ 大なだれ！ いまのうちに どんどん 飛ばそう")
			fvS.Scale = 3
			fvT.TextTransparency = 1
			tw(fvS, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(fvT, 0.3, { TextTransparency = 0 })
		end
	end)

	-- ===== 毎フレーム =====
	local shownTotal = 0
	local lastCombo = 0
	local lastCnt = -1
	local wasFever = false
	local neons: { BasePart } = {}
	local neonBase: { [BasePart]: Color3 } = {}
	local function addNeon(d: Instance)
		if d:IsA("BasePart") and (d.Name == "MonNeon" or d.Name == "Neon") then
			table.insert(neons, d)
			neonBase[d] = d.Color
		end
	end
	for _, d in root:GetDescendants() do
		addNeon(d)
	end
	root.DescendantAdded:Connect(addNeon)
	local neonT = 0
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		local g = (root:GetAttribute("Gauge") :: number? or 0) / Cfg.GAUGE_MAX
		local left = (root:GetAttribute("FeverEnd") :: number? or 0) - workspace:GetServerTimeNow()
		local isF = left > 0
		local isNear = not isF and g >= 0.9

		-- しま模様と キラキラ
		local sp = isF and 260 or 40
		for i, s in stripes do
			local x = ((i - 1) * 100 - t * sp) % 1400 - 100
			s.Position = UDim2.fromOffset(x, -CH / 2)
		end
		for i, s in sparks do
			local ph = (t * (isF and 2.2 or 0.7) + i * 0.37) % 1
			s.ImageTransparency = 1 - math.sin(ph * math.pi) * 0.9
			s.Rotation = t * 90 + i * 20
			if ph < 0.02 then
				s.Position = UDim2.fromOffset(math.random(0, CW), math.random(0, CH - 40))
			end
		end

		-- みんなの 回収数（数字を 回して 増やす）
		local tot = root:GetAttribute("Total") :: number? or 0
		if shownTotal ~= tot then
			local d = tot - shownTotal
			shownTotal = math.abs(d) < 1 and tot or shownTotal + d * math.min(1, dt * 6)
			totalL.Text = fmt(shownTotal)
		end

		-- ゲージ
		if isF then
			fill.Size = UDim2.fromScale(math.clamp(left / Cfg.FEVER_TIME, 0, 1), 1)
			fG.Color = RAINBOW
			fG.Offset = Vector2.new((t * 0.6) % 1 - 0.5, 0)
			pctL.Text = "大なだれ中！"
			gT.Text = "コイン ×" .. Cfg.FEVER_MUL
		else
			fill.Size = UDim2.fromScale(math.max(g, 0.001), 1)
			fG.Color = isNear and ColorSequence.new(Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 200, 80)) or ColorSequence.new(Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 232, 90))
			fG.Offset = Vector2.zero
			pctL.Text = math.floor(g * 100) .. "%"
			gT.Text = "大なだれゲージ"
		end

		-- コンボ
		local cb2 = root:GetAttribute("Combo") :: number? or 0
		if cb2 >= 5 then
			comboL.Text = "コンボ ×" .. cb2
			if cb2 > lastCombo then
				comboS.Scale = 1.35
				tw(comboS, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		else
			comboL.Text = ""
		end
		lastCombo = cb2

		-- ミッション
		local mn = root:GetAttribute("MisN") :: number? or 1
		local mg = root:GetAttribute("MisGoal") :: number? or 150
		local mp = root:GetAttribute("MisProg") :: number? or 0
		misT.Text = "ミッション " .. mn
		misD.Text = "みんなで " .. mg .. "まい 回収しよう"
		mfill.Size = UDim2.fromScale(math.clamp(mp / mg, 0.001, 1), 1)
		misP.Text = fmt(mp) .. " / " .. fmt(mg)

		-- もうすぐ 大なだれ：点滅と ゆれ
		near.Visible = isNear
		if isNear then
			near.TextTransparency = 0.5 - 0.5 * math.sin(t * 10)
			screen.Position = UDim2.fromOffset((math.random() - 0.5) * 6, (math.random() - 0.5) * 6)
		elseif isF and left > Cfg.FEVER_TIME - 1 then
			screen.Position = UDim2.fromOffset((math.random() - 0.5) * 14, (math.random() - 0.5) * 14)
		else
			screen.Position = UDim2.new()
		end

		-- 大なだれ
		fever.Visible = isF
		idle.Visible = not isF
		if isF then
			fvG.Offset = Vector2.new((t * 0.5) % 2 - 1, 0)
			fvG.Rotation = 20
			local c = math.ceil(left)
			if c ~= lastCnt then
				lastCnt = c
				fvCnt.Text = tostring(c)
				fvCntS.Scale = 1.4
				tw(fvCntS, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			fvSub.Text = "コイン ×" .. Cfg.FEVER_MUL .. "　どんどん 飛ばそう！"
			for _, r in rain do
				local v = r:GetAttribute("V") :: number? or 240
				local p = r.Position
				local y = p.Y.Offset + v * dt
				if y > CH + 60 then
					y = -60
					r.Position = UDim2.fromOffset(math.random(0, CW), y)
				else
					r.Position = UDim2.fromOffset(p.X.Offset, y)
				end
				r.Rotation = (r.Rotation + v * dt * 0.6) % 360
			end
		end
		if isF ~= wasFever then
			wasFever = isF
			if not isF then
				push("◆ 大なだれ おわり！ みんな おつかれさま")
			end
		end

		-- 紙ふぶき
		if confT > 0 then
			confT -= dt
			for _, c in confetti do
				local v = c:GetAttribute("V") :: number? or 200
				local r = c:GetAttribute("R") :: number? or 0
				c.Position = c.Position + UDim2.fromOffset(math.sin(t * 3 + v) * 40 * dt, v * dt)
				c.Rotation += r * dt
			end
			if confT <= 0 then
				for _, c in confetti do
					c:Destroy()
				end
				table.clear(confetti)
			end
		end

		-- お知らせの 帯
		tickX -= dt * 170
		tickL.Position = UDim2.fromOffset(tickX, 0)
		if tickX < -tickL.TextBounds.X - 20 then
			nextTick()
		end

		-- ふちと 柱の ネオン
		neonT += dt
		if neonT > 0.05 then
			neonT = 0
			for i, n in neons do
				if isF then
					n.Color = Color3.fromHSV((t * 0.9 + i * 0.08) % 1, 0.7, 1)
				elseif isNear then
					n.Color = math.floor(t * 6) % 2 == 0 and Color3.fromRGB(255, 70, 70) or GOLD
				elseif n.Name == "MonNeon" then
					n.Color = CYAN:Lerp(PINK, 0.5 + 0.5 * math.sin(t * 1.2 + i))
				else
					n.Color = neonBase[n] or n.Color
				end
			end
		end
	end)
end

return Mon
