--!strict
-- 背面パネルの 大きな モニター演出（各プレイヤーの 画面側で 動かす）
-- まん中に マスコット「コインちゃん」。うしろで 光の すじが 回り、ふちを 電飾が 走る
-- 左：みんなの回収数（コインが 飛んで 入る）／右：協力ミッション／下：大なだれメーター／上：お知らせ帯
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Mon = {}

local NAVY = Color3.fromRGB(38, 30, 84)
local GOLD = Color3.fromRGB(255, 196, 48)
local CREAM = Color3.fromRGB(255, 246, 225)
local PINK = Color3.fromRGB(255, 92, 168)
local FONT = Enum.Font.FredokaOne
local JFONT = Enum.Font.GothamBlack
local CW, CH = 1150, 300 -- モニターの 画面（ピクセル）
local MX, MY = 520, 132 -- コインちゃんの 中心
local SEG = 20 -- メーターの 区切り数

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

local function fr(parent: Instance, size: UDim2, pos: UDim2, col: Color3, anchor: Vector2?, z: number?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = col
	f.BorderSizePixel = 0
	f.AnchorPoint = anchor or Vector2.zero
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

local function corner(o: GuiObject, r: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(0.5, 0)
	c.Parent = o
end

local function strokeOf(o: GuiObject, th: number, col: Color3)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = col
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function tx(parent: Instance, text: string, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?, font: Enum.Font?, sth: number?, z: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Text = text
	l.TextSize = ts
	l.TextColor3 = col or CREAM
	l.Font = font or JFONT
	l.ZIndex = z or 2
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = sth or math.max(2, ts / 9)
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
	sg.Brightness = 1.4
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Global
	sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screen = fr(sg, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(16, 8, 44))
	screen.ClipsDescendants = true
	local bgG = Instance.new("UIGradient")
	bgG.Color = ColorSequence.new(Color3.fromRGB(80, 40, 170), Color3.fromRGB(18, 8, 50))
	bgG.Rotation = 90
	bgG.Parent = screen

	-- ===== うしろ：回る 光の すじ =====
	local rays: { Frame } = {}
	for i = 1, 10 do
		local r = fr(screen, UDim2.fromOffset(80, 1500), UDim2.fromOffset(MX, MY), Color3.fromRGB(200, 160, 255), Vector2.new(0.5, 0.5), 1)
		r.BackgroundTransparency = 0.86
		r.Rotation = i * 18
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Rotation = 90
		g.Parent = r
		table.insert(rays, r)
	end
	-- まん中の 光の たま
	local glow = fr(screen, UDim2.fromOffset(320, 320), UDim2.fromOffset(MX, MY), Color3.fromRGB(255, 220, 140), Vector2.new(0.5, 0.5), 1)
	corner(glow)
	local glG = Instance.new("UIGradient")
	glG.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	glG.Parent = glow
	-- キラキラ
	local sparks: { ImageLabel } = {}
	for _ = 1, 18 do
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Image = Img.fxSpark
		i.Size = UDim2.fromOffset(30, 30)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromOffset(math.random(0, CW), math.random(40, 230))
		i.ImageTransparency = 1
		i.ZIndex = 2
		i.Parent = screen
		table.insert(sparks, i)
	end

	-- ===== 大なだれ（虹の 背景と 降るコイン） =====
	local fever = fr(screen, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(1, 1, 1), nil, 3)
	fever.Visible = false
	local fvG = Instance.new("UIGradient")
	fvG.Color = RAINBOW
	fvG.Rotation = 20
	fvG.Parent = fever
	local fvDark = fr(fever, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(30, 10, 60), nil, 3)
	fvDark.BackgroundTransparency = 0.5
	local rain: { ImageLabel } = {}
	for _ = 1, 24 do
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Image = Img.icCoin
		local sz = math.random(34, 70)
		i.Size = UDim2.fromOffset(sz, sz)
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromOffset(math.random(0, CW), math.random(-CH, 0))
		i.ZIndex = 4
		i.Parent = fever
		i:SetAttribute("V", math.random(180, 360))
		table.insert(rain, i)
	end

	-- ===== 左：みんなで回収 =====
	local function panel(x: number): Frame
		local b = fr(screen, UDim2.fromOffset(276, 186), UDim2.fromOffset(x, 40), Color3.fromRGB(20, 10, 56), nil, 5)
		b.BackgroundTransparency = 0.2
		corner(b, UDim.new(0, 26))
		strokeOf(b, 5, GOLD)
		return b
	end
	local lp = panel(14)
	tx(lp, "みんなで 回収", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 10), 32, CREAM, nil, JFONT, 4, 6)
	local totalL = tx(lp, "0", UDim2.new(1, -24, 0, 92), UDim2.fromOffset(12, 50), 90, GOLD, nil, FONT, 7, 6)
	totalL.TextScaled = true
	local totS = Instance.new("UIScale")
	totS.Parent = totalL
	tx(lp, "まい", UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 144), 30, CREAM, nil, JFONT, 4, 6)

	-- ===== 右：協力ミッション =====
	local rp = panel(860)
	local misT = tx(rp, "ミッション 1", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 10), 34, GOLD, nil, JFONT, 4, 6)
	local misD = tx(rp, "みんなで 150まい", UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 52), 30, CREAM, nil, JFONT, 4, 6)
	local mtrack = fr(rp, UDim2.new(1, -36, 0, 36), UDim2.fromOffset(18, 96), Color3.fromRGB(8, 4, 24), nil, 6)
	corner(mtrack)
	local mfill = fr(mtrack, UDim2.fromScale(0, 1), UDim2.new(), Color3.new(1, 1, 1), nil, 6)
	corner(mfill)
	local mG = Instance.new("UIGradient")
	mG.Color = ColorSequence.new(Color3.fromRGB(90, 230, 140), Color3.fromRGB(80, 200, 255))
	mG.Parent = mfill
	local misP = tx(mtrack, "0 / 150", UDim2.fromScale(1, 1), UDim2.new(), 26, CREAM, nil, FONT, 4, 7)
	tx(rp, "クリアで みんなに ボーナス！", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 142), 19, Color3.fromRGB(170, 230, 255), nil, JFONT, 3, 6)

	-- ===== まん中：コインちゃん =====
	local mas = fr(screen, UDim2.fromOffset(150, 150), UDim2.fromOffset(MX, MY), Color3.fromRGB(255, 196, 48), Vector2.new(0.5, 0.5), 8)
	corner(mas)
	strokeOf(mas, 7, Color3.fromRGB(190, 120, 20))
	local masG = Instance.new("UIGradient")
	masG.Color = ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 170, 30))
	masG.Rotation = 90
	masG.Parent = mas
	local masS = Instance.new("UIScale")
	masS.Parent = mas
	local rim = fr(mas, UDim2.fromOffset(118, 118), UDim2.fromScale(0.5, 0.5), Color3.new(), Vector2.new(0.5, 0.5), 9)
	rim.BackgroundTransparency = 1
	corner(rim)
	strokeOf(rim, 4, Color3.fromRGB(235, 160, 30))
	local shineM = fr(mas, UDim2.fromOffset(34, 18), UDim2.fromOffset(30, 24), Color3.new(1, 1, 1), nil, 10)
	shineM.BackgroundTransparency = 0.35
	shineM.Rotation = -30
	corner(shineM)
	local eyes: { Frame } = {}
	for _, ex in { 52, 98 } do
		local e = fr(mas, UDim2.fromOffset(18, 30), UDim2.fromOffset(ex, 64), Color3.fromRGB(40, 24, 20), Vector2.new(0.5, 0.5), 10)
		corner(e)
		local h = fr(e, UDim2.fromOffset(7, 7), UDim2.fromOffset(4, 5), Color3.new(1, 1, 1), nil, 11)
		corner(h)
		table.insert(eyes, e)
	end
	for _, cx in { 34, 116 } do
		local c = fr(mas, UDim2.fromOffset(24, 14), UDim2.fromOffset(cx, 92), Color3.fromRGB(255, 120, 150), Vector2.new(0.5, 0.5), 10)
		c.BackgroundTransparency = 0.25
		corner(c)
	end
	local mouth = fr(mas, UDim2.fromOffset(30, 12), UDim2.fromOffset(75, 104), Color3.fromRGB(170, 40, 50), Vector2.new(0.5, 0.5), 10)
	corner(mouth)
	local crown = tx(mas, "👑", UDim2.fromOffset(80, 60), UDim2.new(0.5, 0, 0, -44), 56, CREAM, Vector2.new(0.5, 0), Enum.Font.GothamBold, 0, 12)
	crown.Visible = false
	-- 吹き出し
	local bub = fr(screen, UDim2.fromOffset(240, 92), UDim2.fromOffset(MX + 92, 52), Color3.new(1, 1, 1), nil, 12)
	corner(bub, UDim.new(0, 24))
	strokeOf(bub, 4, NAVY)
	local tail = fr(bub, UDim2.fromOffset(20, 20), UDim2.fromOffset(-6, 56), Color3.new(1, 1, 1), nil, 12)
	tail.Rotation = 45
	local bubL = tx(bub, "", UDim2.new(1, -20, 1, -12), UDim2.fromOffset(10, 6), 25, NAVY, nil, JFONT, 0, 13)
	bubL.TextWrapped = true
	bubL.UIStroke.Enabled = false
	local bubS = Instance.new("UIScale")
	bubS.Parent = bub

	-- ===== 大なだれの 文字 =====
	local fvT = tx(screen, "大なだれ！", UDim2.fromOffset(500, 120), UDim2.fromOffset(250, 34), 110, GOLD, Vector2.new(0.5, 0), JFONT, 9, 14)
	fvT.Visible = false
	local fvS = Instance.new("UIScale")
	fvS.Parent = fvT
	local fvSub = tx(screen, "コイン ×2", UDim2.fromOffset(480, 50), UDim2.fromOffset(250, 152), 38, CREAM, Vector2.new(0.5, 0), JFONT, 6, 14)
	fvSub.Visible = false
	local fvCnt = tx(screen, "15", UDim2.fromOffset(240, 150), UDim2.fromOffset(950, MY), 150, CREAM, Vector2.new(0.5, 0.5), FONT, 9, 14)
	fvCnt.Visible = false
	local fvCntS = Instance.new("UIScale")
	fvCntS.Parent = fvCnt

	-- ===== 下：大なだれメーター =====
	local meter = fr(screen, UDim2.fromOffset(CW - 28, 58), UDim2.fromOffset(14, 234), Color3.fromRGB(8, 4, 24), nil, 5)
	corner(meter, UDim.new(0, 18))
	strokeOf(meter, 4, GOLD)
	local segs: { Frame } = {}
	local sw = (CW - 28 - 16) / SEG
	for i = 1, SEG do
		local s = fr(meter, UDim2.fromOffset(sw - 6, 42), UDim2.fromOffset(8 + (i - 1) * sw + 3, 8), Color3.fromRGB(40, 30, 70), nil, 6)
		corner(s, UDim.new(0, 8))
		table.insert(segs, s)
	end
	local meterL = tx(meter, "大なだれゲージ 0%", UDim2.fromScale(1, 1), UDim2.new(), 36, CREAM, nil, JFONT, 6, 7)

	-- ===== 上：お知らせ帯 =====
	local tick = fr(screen, UDim2.new(1, 0, 0, 34), UDim2.new(), Color3.fromRGB(8, 4, 24), nil, 15)
	tick.BackgroundTransparency = 0.1
	local tickL = tx(tick, "", UDim2.fromOffset(10, 34), UDim2.fromOffset(CW, 0), 24, CREAM, nil, JFONT, 3, 16)
	tickL.AutomaticSize = Enum.AutomaticSize.X
	tickL.TextXAlignment = Enum.TextXAlignment.Left
	local tips = {
		"★ ドンッ！で コインを 手前の ふちへ 押し出そう！",
		"★ 自分で 押した コインの 60% は 自分に、のこりは みんなで 山分け",
		"★ 押し台に 押されて 落ちても スタート台から やりなおせるよ",
		"★ ときどき 巨大な 宝箱！ みんなで 押すと 全員に ボーナス",
		"★ にじ玉を 落とすと その場の みんなに ボーナス！",
		"★ ゲージが いっぱいで 大なだれ！ 空から コインが ふってくる",
		"★ 協力ミッションを クリアすると みんなに ボーナス ＆ ゲージ +20",
	}
	local queue: { string } = {}
	local tipI = 0
	local tickX = CW
	local function nextTick()
		local s = table.remove(queue, 1) or ""
		if s == "" then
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

	-- ===== ふちの 電飾 =====
	local dots: { Frame } = {}
	do
		local pts = {}
		for x = 16, CW - 16, 30 do
			table.insert(pts, Vector2.new(x, 6))
		end
		for y = 36, CH - 36, 30 do
			table.insert(pts, Vector2.new(CW - 6, y))
		end
		for x = CW - 16, 16, -30 do
			table.insert(pts, Vector2.new(x, CH - 6))
		end
		for y = CH - 36, 36, -30 do
			table.insert(pts, Vector2.new(6, y))
		end
		for _, p in pts do
			local d = fr(screen, UDim2.fromOffset(10, 10), UDim2.fromOffset(p.X, p.Y), CREAM, Vector2.new(0.5, 0.5), 17)
			corner(d)
			table.insert(dots, d)
		end
	end

	-- ===== カットイン =====
	local cut = fr(screen, UDim2.new(1.3, 0, 0, 130), UDim2.new(1.1, 0, 0, MY), PINK, Vector2.new(0, 0.5), 20)
	cut.Rotation = -4
	cut.Visible = false
	local cutG = Instance.new("UIGradient")
	cutG.Parent = cut
	local cutIc = Instance.new("ImageLabel")
	cutIc.BackgroundTransparency = 1
	cutIc.Size = UDim2.fromOffset(150, 150)
	cutIc.Position = UDim2.new(0, 230, 0.5, 0)
	cutIc.AnchorPoint = Vector2.new(0.5, 0.5)
	cutIc.Image = Img.icCoin
	cutIc.ZIndex = 21
	cutIc.Parent = cut
	local cutT = tx(cut, "", UDim2.fromOffset(820, 66), UDim2.fromOffset(330, 12), 56, CREAM, nil, JFONT, 7, 21)
	cutT.TextXAlignment = Enum.TextXAlignment.Left
	local cutS = tx(cut, "", UDim2.fromOffset(820, 40), UDim2.fromOffset(332, 78), 32, GOLD, nil, JFONT, 5, 21)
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
		cutG.Color = c[3] == "bar" and ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(220, 110, 20))
			or c[3] == "mission" and ColorSequence.new(Color3.fromRGB(80, 220, 150), Color3.fromRGB(40, 140, 220))
			or ColorSequence.new(Color3.fromRGB(255, 120, 190), Color3.fromRGB(160, 60, 220))
		cut.Visible = true
		cut.Position = UDim2.new(1.1, 0, 0, MY)
		tw(cut, 0.28, { Position = UDim2.new(-0.15, 0, 0, MY) }, Enum.EasingStyle.Back)
		task.delay(1.9, function()
			tw(cut, 0.25, { Position = UDim2.new(-1.5, 0, 0, MY) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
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

	-- ===== コインちゃんの しゃべり・うごき =====
	local sayUntil = 0
	local jumpV, jumpY = 0, 0
	local mood = "idle" -- idle / happy / wow
	local moodUntil = 0
	local function say(s: string, dur: number?)
		bubL.Text = s
		sayUntil = os.clock() + (dur or 2.2)
		bubS.Scale = 0.7
		tw(bubS, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	local function hop(power: number, m: string?)
		if jumpY <= 0.5 then
			jumpV = power
		end
		masS.Scale = 1.12
		tw(masS, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		if m then
			mood = m
			moodUntil = os.clock() + 1.5
		end
	end
	local idleLines = { "ドンッ！で 押しだそう！", "押し台に 乗ると たのしいよ", "にじ玉 でないかな～", "ゲージを ためて 大なだれ！", "ふちの ギリギリを ねらえ！", "落ちないように 気をつけて！" }
	local idleI = 0
	say(idleLines[1], 4)

	-- 回収数へ コインが 飛んでいく
	local function flyCoins(n: number)
		for k = 1, math.min(n, 6) do
			local i = Instance.new("ImageLabel")
			i.BackgroundTransparency = 1
			i.Image = Img.icCoin
			i.Size = UDim2.fromOffset(44, 44)
			i.AnchorPoint = Vector2.new(0.5, 0.5)
			i.Position = UDim2.fromOffset(MX + math.random(-300, 300), CH + 20)
			i.ZIndex = 18
			i.Parent = screen
			task.delay(k * 0.05, function()
				tw(i, 0.55, { Position = UDim2.fromOffset(152, 100), Size = UDim2.fromOffset(26, 26), Rotation = math.random(-200, 200) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(0.56, function()
					i:Destroy()
					totS.Scale = 1.15
					tw(totS, 0.15, { Scale = 1 })
				end)
			end)
		end
	end

	-- 紙ふぶき
	local confetti: { Frame } = {}
	local confT = 0
	local function burstConfetti()
		for _, c in confetti do
			c:Destroy()
		end
		table.clear(confetti)
		for _ = 1, 44 do
			local c = fr(screen, UDim2.fromOffset(math.random(12, 22), math.random(8, 14)), UDim2.fromOffset(math.random(0, CW), math.random(-120, -10)), Color3.fromHSV(math.random(), 0.7, 1), nil, 19)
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
		if m.t == "fx" then
			local n, rare = 0, false
			for _, e in m.l do
				n += 1
				if e[2] ~= 1 then
					rare = true
				end
			end
			flyCoins(n)
			if rare then
				hop(260, "wow")
				say("おおっ！ お宝が 落ちた！")
			elseif n >= 3 and os.clock() > sayUntil then
				hop(160, "happy")
				say(n >= 5 and "ドサッと きた～！" or "いいね いいね！", 1.4)
			end
		elseif m.t == "cut" then
			if m.k == "bar" then
				addCut(m.who .. " さんの", "金の延べ棒！ 価値 ×10", "bar")
				say("ピカピカの 延べ棒だ！")
			elseif m.k == "orb" then
				addCut(m.who .. " さんの", "にじ玉！ 落ちたら みんなに ボーナス", "orb")
				say("にじ玉！ 落ちろ～！")
			end
			hop(220, "wow")
		elseif m.t == "chest" then
			addCut("巨大な 宝箱 が 出た！", "みんなで 押して 手前に 落とそう！", "bar")
			hop(300, "wow")
			say("宝箱だ！ みんなで 押そう！", 3)
		elseif m.t == "chestGot" then
			addCut("宝箱 ゲット！", (m.who ~= "" and m.who .. " さん ナイス！" or "みんなに ボーナス！"), "mission")
			burstConfetti()
			hop(340, "happy")
			say("やった～！ 宝箱 ゲット！", 3)
		elseif m.t == "push" then
			if m.n >= 4 and os.clock() > sayUntil then
				say("ナイス ドンッ！", 1.2)
				hop(150, "happy")
			end
		elseif m.t == "orb" then
			addCut("にじ玉 ボーナス！", m.who .. " さんの おかげで みんなに コイン", "orb")
			hop(300, "happy")
			say("ありがとう！ みんなに ボーナス！")
		elseif m.t == "mission" then
			addCut("ミッション " .. m.n .. " クリア！", "みんなに ボーナス ＆ ゲージ +20", "mission")
			burstConfetti()
			push("◆ ミッション " .. m.n .. " クリア！ みんな ナイス！")
			hop(320, "happy")
			say("ミッション クリア！ やったね！", 3)
			sfx("sfx_hanabi", 0.6)
		elseif m.t == "cele" or m.t == "msg" then
			push("◆ " .. tostring(m.s))
		elseif m.t == "fever" then
			push("◆ 大なだれ！ いまのうちに どんどん 飛ばそう")
			fvS.Scale = 3
			fvT.TextTransparency = 1
			tw(fvS, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(fvT, 0.3, { TextTransparency = 0 })
			hop(360, "happy")
			say("大なだれだ～！！", 3)
		end
	end)

	-- ===== 毎フレーム =====
	local shownTotal = 0
	local lastCombo = 0
	local lastCnt = -1
	local wasFever = false
	local blinkAt = os.clock() + 2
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
	local nearSaid = false

	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		local g = (root:GetAttribute("Gauge") :: number? or 0) / Cfg.GAUGE_MAX
		local left = (root:GetAttribute("FeverEnd") :: number? or 0) - workspace:GetServerTimeNow()
		local isF = left > 0
		local isNear = not isF and g >= 0.9

		-- 光の すじ
		local rs = isF and 60 or (isNear and 30 or 8)
		for i, r in rays do
			r.Rotation = i * 18 + t * rs
			if isF then
				r.BackgroundColor3 = Color3.fromHSV((t * 0.4 + i * 0.1) % 1, 0.6, 1)
			elseif isNear then
				r.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
			else
				r.BackgroundColor3 = Color3.fromRGB(200, 160, 255)
			end
		end
		glow.Size = UDim2.fromOffset(300 + math.sin(t * 2) * 20, 300 + math.sin(t * 2) * 20)
		for i, s in sparks do
			local ph = (t * (isF and 2.2 or 0.7) + i * 0.37) % 1
			s.ImageTransparency = 1 - math.sin(ph * math.pi) * 0.9
			s.Rotation = t * 90 + i * 20
			if ph < 0.02 then
				s.Position = UDim2.fromOffset(math.random(0, CW), math.random(40, 230))
			end
		end

		-- みんなの 回収数
		local tot = root:GetAttribute("Total") :: number? or 0
		if shownTotal ~= tot then
			local d = tot - shownTotal
			shownTotal = math.abs(d) < 1 and tot or shownTotal + d * math.min(1, dt * 6)
			totalL.Text = fmt(shownTotal)
		end

		-- ミッション
		local mn = root:GetAttribute("MisN") :: number? or 1
		local mg = root:GetAttribute("MisGoal") :: number? or 150
		local mp = root:GetAttribute("MisProg") :: number? or 0
		misT.Text = "ミッション " .. mn
		misD.Text = "みんなで " .. mg .. "まい"
		mfill.Size = UDim2.fromScale(math.clamp(mp / mg, 0.001, 1), 1)
		misP.Text = fmt(mp) .. " / " .. fmt(mg)

		-- メーター
		local lit = isF and SEG or math.floor(g * SEG)
		for i, s in segs do
			if isF then
				s.BackgroundColor3 = Color3.fromHSV((i / SEG + t * 0.8) % 1, 0.65, 1)
			elseif i <= lit then
				local base = Color3.fromRGB(255, 170, 40):Lerp(Color3.fromRGB(255, 60, 110), i / SEG)
				s.BackgroundColor3 = isNear and (math.floor(t * 8) % 2 == 0 and Color3.fromRGB(255, 80, 80) or GOLD) or base
			elseif i == lit + 1 then
				s.BackgroundColor3 = math.floor(t * 4) % 2 == 0 and Color3.fromRGB(120, 90, 60) or Color3.fromRGB(40, 30, 70)
			else
				s.BackgroundColor3 = Color3.fromRGB(40, 30, 70)
			end
		end
		meterL.Text = isF and string.format("大なだれ中！ のこり %d秒", math.ceil(left)) or ("大なだれゲージ " .. math.floor(g * 100) .. "%")

		-- コンボ
		local cb = root:GetAttribute("Combo") :: number? or 0
		if cb >= 8 and cb > lastCombo and cb % 4 == 0 then
			say("コンボ ×" .. cb .. "！", 1.2)
			hop(200, "happy")
		end
		lastCombo = cb

		-- ゆれ
		if isNear then
			screen.Position = UDim2.fromOffset((math.random() - 0.5) * 6, (math.random() - 0.5) * 6)
		elseif isF and left > Cfg.FEVER_TIME - 1 then
			screen.Position = UDim2.fromOffset((math.random() - 0.5) * 16, (math.random() - 0.5) * 16)
		else
			screen.Position = UDim2.new()
		end
		if isNear and not nearSaid then
			nearSaid = true
			say("あと少しで 大なだれ…！", 3)
			hop(180, "wow")
		elseif not isNear then
			nearSaid = false
		end

		-- 大なだれ
		fever.Visible = isF
		fvT.Visible = isF
		fvSub.Visible = isF
		fvCnt.Visible = isF
		lp.Visible = not isF
		rp.Visible = not isF
		crown.Visible = isF
		if isF then
			fvG.Offset = Vector2.new((t * 0.5) % 2 - 1, 0)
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
					r.Position = UDim2.fromOffset(math.random(0, CW), -60)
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
				say("たのしかった～！ また ためよう！", 3)
			end
		end

		-- コインちゃん：ぴょこぴょこ・まばたき・表情
		jumpV -= 900 * dt
		jumpY = math.max(0, jumpY + jumpV * dt)
		if jumpY <= 0 and jumpV < 0 then
			jumpV = 0
		end
		if isF and jumpY <= 0 then
			jumpV = 260 -- 大なだれ中は はしゃぐ
		end
		local bob = math.sin(t * 2.4) * 6
		mas.Position = UDim2.fromOffset(MX, MY + bob - jumpY)
		mas.Rotation = math.sin(t * 1.7) * 6 + (jumpY > 0 and math.sin(t * 20) * 4 or 0)
		if t > blinkAt then
			for _, e in eyes do
				e.Size = UDim2.fromOffset(20, 4)
			end
			if t > blinkAt + 0.12 then
				blinkAt = t + 2 + math.random() * 2.5
			end
		else
			for _, e in eyes do
				e.Size = (mood == "wow" and t < moodUntil) and UDim2.fromOffset(22, 34) or UDim2.fromOffset(18, 30)
			end
		end
		local m2 = (t < moodUntil or isF) and (isF and "happy" or mood) or "idle"
		if m2 == "happy" then
			mouth.Size = UDim2.fromOffset(40, 24)
		elseif m2 == "wow" then
			mouth.Size = UDim2.fromOffset(20, 22)
		else
			mouth.Size = UDim2.fromOffset(30, 12)
		end
		-- 吹き出し：しばらく 何もなければ ふだんの セリフ
		if t > sayUntil + 3 and not isF then
			idleI = idleI % #idleLines + 1
			say(idleLines[idleI], 4)
		end
		bub.Visible = t < sayUntil + 0.2 or isF
		bub.Position = UDim2.fromOffset(MX + 92, 40 + bob * 0.5 - jumpY * 0.3)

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

		-- お知らせ帯
		tickX -= dt * 170
		tickL.Position = UDim2.fromOffset(tickX, 0)
		if tickX < -tickL.TextBounds.X - 20 then
			nextTick()
		end

		-- ふちの 電飾・柱の ネオン
		neonT += dt
		if neonT > 0.05 then
			neonT = 0
			local step = math.floor(t * (isF and 18 or (isNear and 12 or 6)))
			for i, d in dots do
				if isF then
					d.BackgroundColor3 = Color3.fromHSV((i * 0.03 + t) % 1, 0.6, 1)
				elseif isNear then
					d.BackgroundColor3 = (i + step) % 2 == 0 and Color3.fromRGB(255, 80, 80) or GOLD
				else
					d.BackgroundColor3 = (i + step) % 5 == 0 and GOLD or Color3.fromRGB(120, 100, 170)
				end
			end
			for i, n in neons do
				if isF then
					n.Color = Color3.fromHSV((t * 0.9 + i * 0.08) % 1, 0.7, 1)
				elseif isNear then
					n.Color = math.floor(t * 6) % 2 == 0 and Color3.fromRGB(255, 70, 70) or GOLD
				elseif n.Name == "MonNeon" then
					n.Color = Color3.fromRGB(70, 220, 255):Lerp(PINK, 0.5 + 0.5 * math.sin(t * 1.2 + i))
				else
					n.Color = neonBase[n] or n.Color
				end
			end
		end
	end)
end

return Mon
