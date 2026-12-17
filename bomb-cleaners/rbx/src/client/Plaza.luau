--!nonstrict
-- 広場：自由に歩ける場所。ほかの人が見える・吹き出しで話す・練習ボムを投げる（当たるとふっとぶだけ）・的あて
-- 表示は対戦と同じ「床の上に立つドット絵」。盤面からはなれた場所（OX, OZ）に作る
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")

local M = {}

local W, H = 120, 84 -- 広さ（スタッド）。サーバーと同じ
local OX, OZ = 4000, 0 -- 盤面からはなす
local SPEED = 14 -- 歩く速さ（スタッド/秒）
local CH_K = 0.068
local DIR_P = { "r_", "l_", "f_", "b_" }
local THROW_D = 16 -- 投げるきょり
local FLY = 0.7
local GAME_T = 30 -- 的あての時間

-- 置き物 { 絵, x, y, はば（スタッド）, ぶつかる半径 }
local PROPS = {
	{ "pzStage", 60, 12, 18, 7 },
	{ "pzFountain", 60, 42, 16, 7 },
	{ "pzBench", 44, 54, 9, 3 },
	{ "pzBench", 76, 54, 9, 3 },
	{ "pzTree", 8, 8, 12, 3 },
	{ "pzTree", 112, 8, 12, 3 },
	{ "pzTree", 6, 74, 12, 3 },
	{ "pzTree", 114, 74, 12, 3 },
	{ "pzTree", 96, 30, 11, 3 },
	{ "pzLamp", 42, 30, 4, 1 },
	{ "pzLamp", 78, 30, 4, 1 },
	{ "pzLamp", 42, 68, 4, 1 },
	{ "pzLamp", 78, 68, 4, 1 },
	{ "pzFlower", 100, 50, 12, 5 },
	{ "pzFlower", 88, 72, 10, 4 },
	{ "pzBin", 32, 56, 3, 1 },
	{ "pzBin", 90, 56, 3, 1 },
	{ "pzGate", 60, 83, 20, 0 },
	{ "pzFence", 6, 26, 10, 0 },
	{ "pzFence", 40, 26, 10, 0 },
	{ "pzSign", 22, 34, 6, 2 },
	{ "pzCrate", 32, 36, 5, 2 },
}
-- 的あてのコーナー（左上）：的は奥を左右に動く。看板の近くで始められる
local SIGN_X, SIGN_Y = 22, 34
local TGT = { { y = 9, sp = 0.9, ph = 0 }, { y = 15, sp = 1.3, ph = 2 }, { y = 21, sp = 0.7, ph = 4 } }
local TGT_X0, TGT_X1 = 6, 42
local SPAWN_X, SPAWN_Y = 60, 62

local C: any -- クライアント本体から受けとる道具
local root: Folder?
local hud: ScreenGui?
local on = false
local me = { x = SPAWN_X, y = SPAWN_Y, f = 3, vx = 0, vy = 0, walkT = 0, moveT = -10, kbT = -10, kbx = 0, kby = 0, fx = 0, fy = 1 }
local mySpr, myTag
local others: { [number]: any } = {}
local sendT, lastSent = 0, ""
local throwT = 0
local held: { [Enum.KeyCode]: boolean } = {}
local stick = Vector2.zero
local tgtSpr = {}
local tgtPop = { 0, 0, 0 }
local game0 = { on = false, t0 = 0, n = 0 }
local signLbl: TextLabel?
local timeLbl: TextLabel?
local startBtn: GuiObject?
local bestToday = 0
local conns: { RBXScriptConnection } = {}
local HIDE = { "BC_HUD", "BC_Joy" } -- 広場では対戦の画面（点数・ハート・ボタン）をかくす
local hidden: { [string]: boolean } = {}

local function wp(x: number, y: number, h: number?): Vector3
	return Vector3.new(OX + x, h or 0.05, OZ + y)
end

-- 絵を世界の x,y に立てる（足もとを基準に）
local function place(o: any, x: number, y: number, lift: number?)
	o.att.WorldPosition = wp(x, y)
	o.bb.StudsOffset = Vector3.new((0.5 - o.ax) * o.w, (o.ay - 0.5) * o.h + (lift or 0), 0)
end

local function nameTag(spr: any, text: string, col: Color3): BillboardGui
	local tag = Instance.new("BillboardGui")
	tag.Adornee = spr.att
	tag.Size = UDim2.fromOffset(140, 22)
	tag.StudsOffset = Vector3.new(0, 7.6, 0)
	tag.AlwaysOnTop = true
	tag.LightInfluence = 0
	tag.MaxDistance = 100000
	tag.Parent = root
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 13
	l.TextColor3 = col
	l.TextStrokeTransparency = 0.2
	l.Text = text
	l.Parent = tag
	return tag
end

-- 頭の上の吹き出し（チャット・スタンプ）
local function bubble(spr: any, text: string?, stampI: number?)
	local old = spr.att:FindFirstChild("pzBub")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "pzBub"
	bb.Adornee = spr.att
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 100000
	bb.StudsOffset = Vector3.new(0, 10, 0)
	bb.Parent = spr.att
	if stampI then
		local iw = C.stampImgW(stampI, 56)
		if iw > 0 then
			bb.Size = UDim2.fromOffset(iw * 0.6, 34)
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1
			im.Size = UDim2.fromScale(1, 1)
			C.setImg(im, "stamp" .. stampI)
			im.Parent = bb
		else
			text = C.Config.Stamps[stampI]
		end
	end
	if text then
		bb.Size = UDim2.fromOffset(220, 60)
		local f = Instance.new("TextLabel")
		f.AutomaticSize = Enum.AutomaticSize.XY
		f.AnchorPoint = Vector2.new(0.5, 1)
		f.Position = UDim2.fromScale(0.5, 1)
		f.Size = UDim2.fromOffset(0, 0)
		f.BackgroundColor3 = Color3.fromRGB(255, 252, 240)
		f.Font = Enum.Font.GothamBold
		f.TextSize = 14
		f.TextColor3 = Color3.fromRGB(25, 25, 25)
		f.TextWrapped = true
		f.Text = text
		f.Parent = bb
		local c = Instance.new("UISizeConstraint")
		c.MaxSize = Vector2.new(210, 60)
		c.Parent = f
		local p = Instance.new("UIPadding")
		p.PaddingLeft, p.PaddingRight, p.PaddingTop, p.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 4), UDim.new(0, 4)
		p.Parent = f
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke")
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Thickness = 2
		st.Parent = f
	end
	task.delay(5, function()
		if bb.Parent then
			bb:Destroy()
		end
	end)
end

local function flashAt(name: string, x: number, y: number, width: number, dur: number, grow: number?)
	local o = C.newSpr(name, C.kForWidth(name, width), { top = true })
	place(o, x, y, 0)
	o.bb.StudsOffset = Vector3.new(0, 1.2, 0)
	local w0, h0 = o.w, o.h
	TS:Create(o.img, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
	if grow then
		TS:Create(o.bb, TweenInfo.new(dur * 0.5), { Size = UDim2.fromScale(w0 * grow, h0 * grow) }):Play()
	end
	task.delay(dur + 0.05, function()
		C.sprKill(o)
	end)
end

local function blocked(x: number, y: number): boolean
	if x < 2 or x > W - 2 or y < 4 or y > H - 3 then
		return true
	end
	if y < 26 and x < 46 and y > 4 then
		-- 的あてのコーナーの奥（的の動くところ）には入れない
		return y < 24
	end
	for _, p in PROPS do
		local r = p[5]
		if r > 0 and (x - p[2]) ^ 2 + ((y - p[3]) * 1.6) ^ 2 < r * r then
			return true
		end
	end
	return false
end

local function charName(c: string, f: number, walking: boolean, walkT: number, t: number): string
	local d = DIR_P[f] or "f_"
	local nm = if walking then d .. "walk" .. (math.floor(walkT * 9) % 4 + 1) else d .. "idle" .. (math.floor(t * 2) % 2 + 1)
	local full = c .. "_" .. nm
	if C.SS[full] then
		return full
	end
	return "minato_" .. nm
end

local function newOther(u: number, x: number, y: number, f: number, c: string, n: string)
	if others[u] then
		C.sprKill(others[u].spr)
		others[u].tag:Destroy()
	end
	local s = C.newSpr("minato_f_idle1", CH_K, {})
	local o = { spr = s, tag = nameTag(s, n, Color3.fromRGB(255, 255, 255)), x = x, y = y, tx = x, ty = y, f = f, c = c, walkT = 0, moveT = -10 }
	others[u] = o
end

local function dropOthers()
	for u, o in others do
		C.sprKill(o.spr)
		o.tag:Destroy()
		others[u] = nil
	end
end

-- 練習ボム：放物線で飛んで、着地でぽんっ。的に当たれば点
local function bombFly(fx: number, fy: number, tx: number, ty: number, mine: boolean)
	local b = C.newSpr("bomb1", C.kForWidth("bomb1", 3), {})
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / FLY, 0, 1)
		local x, y = fx + (tx - fx) * k, fy + (ty - fy) * k
		place(b, x, y, 8 * 4 * k * (1 - k))
		b.img.Rotation = k * 540
		if k >= 1 then
			conn:Disconnect()
			C.sprKill(b)
			flashAt("starburst", tx, ty, 7, 0.45, 1.4)
			C.sfx("sfx_g_pop", 0.6)
			if mine then
				-- 的に当たったか（自分の画面の的だけ）
				local now = os.clock()
				for i, tg in TGT do
					local gx = TGT_X0 + (math.sin(now * tg.sp + tg.ph) + 1) / 2 * (TGT_X1 - TGT_X0)
					if now > tgtPop[i] and (tx - gx) ^ 2 + (ty - tg.y) ^ 2 < 3.4 ^ 2 then
						tgtPop[i] = now + 0.8
						flashAt("stars1", gx, tg.y, 5, 0.6, 1.3)
						C.sfx("sfx_coin", 0.7)
						if game0.on then
							game0.n += 1
						end
					end
				end
			end
		end
	end)
end

local function throw()
	if not on or os.clock() - throwT < 0.75 then
		return
	end
	throwT = os.clock()
	local l = math.sqrt(me.fx * me.fx + me.fy * me.fy)
	local dx, dy = if l > 0 then me.fx / l else 0, if l > 0 then me.fy / l else 1
	C.ev:FireServer({ t = "pzTh", x = me.x + dx * THROW_D, y = me.y + dy * THROW_D })
end

local function drawSign(top: { any }?)
	if not signLbl then
		return
	end
	local s = "<b>的あて　今日の上位</b>"
	for i, e in top or {} do
		s ..= "\n" .. i .. ". " .. e.n .. "　" .. e.s
	end
	if not top or #top == 0 then
		s ..= "\nまだだれもいない"
	end
	s ..= "\n<font color=\"#FFD21E\">自分のベスト " .. bestToday .. "</font>"
	signLbl.Text = s
end

local function buildWorld()
	local f = Instance.new("Folder")
	f.Name = "BC_Plaza"
	f.Parent = workspace
	root = f
	local base = Instance.new("Part")
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch, base.CastShadow = true, false, false, false, false
	base.Size = Vector3.new(W * 3, 1, H * 3)
	base.CFrame = CFrame.new(wp(W / 2, H / 2, -0.7))
	base.Color = Color3.fromRGB(120, 170, 90)
	base.Material = Enum.Material.SmoothPlastic
	base.Parent = f
	local floor = base:Clone()
	floor.Size = Vector3.new(W, 1, H)
	floor.CFrame = CFrame.new(wp(W / 2, H / 2, -0.5))
	floor.Color = Color3.new(1, 1, 1)
	floor.Parent = f
	local tx = Instance.new("Texture")
	tx.Face = Enum.NormalId.Top
	tx.Texture = C.IMG.pz_floor or ""
	tx.StudsPerTileU, tx.StudsPerTileV = 16, 16
	tx.Parent = floor
	for _, p in PROPS do
		if C.SS[p[1]] then
			local o = C.newSpr(p[1], C.kForWidth(p[1], p[4]), {})
			place(o, p[2], p[3])
			o.bb.Parent = f
		end
	end
	-- 看板の上に今日の上位
	local sb = Instance.new("BillboardGui")
	local a = Instance.new("Attachment")
	a.WorldPosition = wp(SIGN_X, SIGN_Y)
	a.Parent = workspace.Terrain
	sb.Adornee = a
	sb.Size = UDim2.fromOffset(130, 58)
	sb.StudsOffset = Vector3.new(0, 10, 0)
	sb.LightInfluence = 0
	sb.MaxDistance = 100000
	sb.Parent = f
	local l = Instance.new("TextLabel")
	l.BackgroundColor3 = Color3.fromRGB(24, 20, 48)
	l.BackgroundTransparency = 0.15
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 10
	l.TextColor3 = Color3.new(1, 1, 1)
	l.RichText = true
	l.Parent = sb
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 8)
	signLbl = l
	drawSign(nil)
	-- 的（自分の画面だけで動く）
	for i in TGT do
		local o = C.newSpr("pzTarget", C.kForWidth("pzTarget", 5), {})
		o.bb.Parent = f
		tgtSpr[i] = o
	end
end

local function buildHud()
	local g = Instance.new("ScreenGui")
	g.Name = "BC_PlazaHud"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 12
	g.Enabled = false
	g.Parent = C.pgui
	hud = g
	local ui = Instance.new("Frame")
	ui.BackgroundTransparency = 1
	ui.Size = UDim2.fromScale(1, 1)
	ui.Parent = g
	local sc = Instance.new("UIScale")
	sc.Parent = ui
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local k = math.clamp(math.min(vp.X / 900, vp.Y / 520), 0.55, 1.25)
		sc.Scale = k
		ui.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	fit()
	table.insert(conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	-- もどる（ロブロックスのボタンの下）
	local back = C.homeBtnMake(ui, "もどる", UDim2.fromOffset(110, 44), UDim2.fromOffset(16, 84))
	back.Activated:Connect(function()
		M.exit()
	end)
	local title = C.utext(ui, UDim2.fromOffset(300, 30), UDim2.new(0.5, 0, 0, 10), 22, Color3.fromRGB(255, 210, 30), Vector2.new(0.5, 0))
	title.Text = "広場"
	-- 投げる（右下の大きな丸）
	local tb = Instance.new("ImageButton")
	tb.BackgroundTransparency = 1
	tb.ScaleType = Enum.ScaleType.Fit
	tb.Size = UDim2.fromOffset(110, 110)
	tb.AnchorPoint = Vector2.new(1, 1)
	tb.Position = UDim2.new(1, -24, 1, -24)
	C.setImg(tb, "btnBomb")
	tb.Parent = ui
	local tl = C.utext(tb, UDim2.new(1, 0, 0, 20), UDim2.new(0.5, 0, 1, 4), 15, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
	tl.Text = "投げる"
	tb.Activated:Connect(throw)
	-- スタンプ
	local stb = Instance.new("ImageButton")
	stb.BackgroundTransparency = 1
	stb.ScaleType = Enum.ScaleType.Fit
	stb.Size = UDim2.fromOffset(60, 60)
	stb.AnchorPoint = Vector2.new(1, 1)
	stb.Position = UDim2.new(1, -150, 1, -30)
	C.setImg(stb, "btnChat")
	stb.Parent = ui
	local list = C.stampPick(ui, UDim2.new(1, -150, 1, -100), Vector2.new(1, 1))
	stb.Activated:Connect(function()
		list.Visible = not list.Visible
	end)
	-- 的あてスタート（看板の近くで出る）
	local sbtn, sl = C.homeBtnMake(ui, "的あてスタート", UDim2.fromOffset(200, 50), UDim2.new(1, -150, 1, -150), Vector2.new(1, 1))
	sl.TextSize = 16
	sbtn.Visible = false
	startBtn = sbtn
	sbtn.Activated:Connect(function()
		if game0.on then
			return
		end
		game0.on, game0.t0, game0.n = true, os.clock(), 0
		C.sfx("sfx_go", 0.7)
	end)
	local tm = C.utext(ui, UDim2.fromOffset(360, 40), UDim2.new(0.5, 0, 0, 44), 26, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
	tm.Visible = false
	timeLbl = tm
	-- スマホ：左半分のスティック（どの向きにも動ける）
	if UIS.TouchEnabled then
		local joy = Instance.new("Frame")
		joy.BackgroundColor3 = Color3.new(1, 1, 1)
		joy.BackgroundTransparency = 0.8
		joy.AnchorPoint = Vector2.new(0.5, 0.5)
		joy.Size = UDim2.fromOffset(120, 120)
		joy.Visible = false
		joy.Parent = g
		Instance.new("UICorner", joy).CornerRadius = UDim.new(1, 0)
		local knob = Instance.new("Frame")
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.BackgroundTransparency = 0.35
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Size = UDim2.fromOffset(50, 50)
		knob.Position = UDim2.fromScale(0.5, 0.5)
		knob.Parent = joy
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
		local jIn: InputObject? = nil
		local jO = Vector2.zero
		table.insert(conns, UIS.InputBegan:Connect(function(input, gp)
			if not on or gp or input.UserInputType ~= Enum.UserInputType.Touch or jIn then
				return
			end
			local p = Vector2.new(input.Position.X, input.Position.Y)
			if p.X < g.AbsoluteSize.X * 0.5 then
				jIn, jO = input, p
				joy.Position = UDim2.fromOffset(p.X, p.Y)
				knob.Position = UDim2.fromScale(0.5, 0.5)
				joy.Visible = true
			end
		end))
		table.insert(conns, UIS.InputChanged:Connect(function(input)
			if input ~= jIn then
				return
			end
			local d = Vector2.new(input.Position.X, input.Position.Y) - jO
			if d.Magnitude > 50 then
				d = d.Unit * 50
			end
			knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
			stick = if d.Magnitude < 10 then Vector2.zero else d / 50
		end))
		table.insert(conns, UIS.InputEnded:Connect(function(input)
			if input == jIn then
				jIn = nil
				stick = Vector2.zero
				joy.Visible = false
			end
		end))
	end
end

local KEYS = {
	[Enum.KeyCode.W] = Vector2.new(0, -1), [Enum.KeyCode.Up] = Vector2.new(0, -1),
	[Enum.KeyCode.S] = Vector2.new(0, 1), [Enum.KeyCode.Down] = Vector2.new(0, 1),
	[Enum.KeyCode.A] = Vector2.new(-1, 0), [Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.D] = Vector2.new(1, 0), [Enum.KeyCode.Right] = Vector2.new(1, 0),
}

local function step(dt: number)
	if not on then
		return
	end
	local t = os.clock()
	-- 入力
	local v = stick
	if v.Magnitude < 0.01 then
		local k = Vector2.zero
		for key, d in KEYS do
			if held[key] then
				k += d
			end
		end
		v = if k.Magnitude > 0 then k.Unit else Vector2.zero
	end
	local walking = false
	if t - me.kbT < 0.35 then
		-- ふっとび中は動かせない
		local k = 1 - (t - me.kbT) / 0.35
		local nx, ny = me.x + me.kbx * 34 * k * dt, me.y + me.kby * 34 * k * dt
		if not blocked(nx, ny) then
			me.x, me.y = nx, ny
		end
	elseif v.Magnitude > 0.05 then
		local sp = SPEED * math.min(v.Magnitude, 1)
		local nx, ny = me.x + v.X * sp * dt, me.y + v.Y * sp * dt
		if not blocked(nx, me.y) then
			me.x = nx
		end
		if not blocked(me.x, ny) then
			me.y = ny
		end
		me.fx, me.fy = v.X, v.Y
		if math.abs(v.X) > math.abs(v.Y) then
			me.f = if v.X > 0 then 1 else 2
		else
			me.f = if v.Y > 0 then 3 else 4
		end
		me.walkT += dt
		walking = true
	end
	C.sprSet(mySpr, charName(C.getC(), me.f, walking, me.walkT, t))
	place(mySpr, me.x, me.y, if t - me.kbT < 0.35 then 2.5 * math.sin((t - me.kbT) / 0.35 * math.pi) else 0)
	-- 位置を送る（10回/秒、変わったときだけ）
	if t - sendT > 0.1 then
		local s = string.format("%.1f,%.1f,%d", me.x, me.y, me.f)
		if s ~= lastSent then
			lastSent = s
			C.ev:FireServer({ t = "pzMv", x = me.x, y = me.y, f = me.f })
		end
		sendT = t
	end
	-- ほかの人（届いた位置へなめらかに）
	for _, o in others do
		local dx, dy = o.tx - o.x, o.ty - o.y
		local d = math.sqrt(dx * dx + dy * dy)
		local mv = d > 0.05
		if d > 30 then
			o.x, o.y = o.tx, o.ty
		elseif mv then
			local k = math.min(1, dt * 10)
			o.x += dx * k
			o.y += dy * k
			o.walkT += dt
			o.moveT = t
		end
		local wk = t - o.moveT < 0.15
		C.sprSet(o.spr, charName(o.c, o.f, wk, o.walkT, t))
		place(o.spr, o.x, o.y, if o.kbT and t - o.kbT < 0.35 then 2.5 * math.sin((t - o.kbT) / 0.35 * math.pi) else 0)
	end
	-- 的
	for i, tg in TGT do
		local o = tgtSpr[i]
		if o then
			local gx = TGT_X0 + (math.sin(t * tg.sp + tg.ph) + 1) / 2 * (TGT_X1 - TGT_X0)
			place(o, gx, tg.y)
			o.img.ImageTransparency = if t < tgtPop[i] then 0.75 else 0
		end
	end
	-- 的あて
	local near = (me.x - SIGN_X) ^ 2 + (me.y - SIGN_Y) ^ 2 < 12 ^ 2
	if startBtn then
		startBtn.Visible = near and not game0.on
	end
	if game0.on and timeLbl then
		local left = GAME_T - (t - game0.t0)
		timeLbl.Visible = true
		timeLbl.Text = string.format("的あて　のこり %d 秒　　%d 点", math.max(0, math.ceil(left)), game0.n)
		if left <= 0 then
			game0.on = false
			C.ev:FireServer({ t = "pzScore", s = game0.n })
			C.sfx("sfx_win", 0.6)
			task.delay(3, function()
				if timeLbl and not game0.on then
					timeLbl.Visible = false
				end
			end)
		end
	end
	-- カメラ：自分を追いかける（ななめ上から）
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 30
	local pitch = math.rad(58)
	local cx = math.clamp(me.x, 26, W - 26)
	local cy = math.clamp(me.y, 14, H - 10)
	local center = wp(cx, cy, 0)
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, math.sin(pitch), math.cos(pitch)) * 118, center)
end

function M.msg(m: any)
	if not on then
		return
	end
	local t = m.t
	if t == "pzList" then
		dropOthers()
		for _, o in m.l do
			newOther(o.u, o.x, o.y, o.f, o.c, o.n)
		end
		bestToday = m.b or 0
		drawSign(m.top)
	elseif t == "pzJoin" then
		newOther(m.u, m.x, m.y, m.f, m.c, m.n)
	elseif t == "pzOut" then
		local o = others[m.u]
		if o then
			C.sprKill(o.spr)
			o.tag:Destroy()
			others[m.u] = nil
		end
	elseif t == "pzP" then
		for _, e in m.l do
			local o = others[e[1]]
			if o then
				o.tx, o.ty, o.f = e[2], e[3], e[4]
			end
		end
	elseif t == "pzCh" then
		local o = others[m.u]
		if o then
			o.c = m.c
		end
	elseif t == "pzB" then
		bombFly(m.x, m.y, m.tx, m.ty, m.u == Players.LocalPlayer.UserId)
	elseif t == "pzHit" then
		if m.u == Players.LocalPlayer.UserId then
			me.kbT, me.kbx, me.kby = os.clock(), m.dx, m.dy
			flashAt("stars2", me.x, me.y, 5, 0.8, 1.2)
			C.sfx("sfx_hit", 0.6)
		else
			local o = others[m.u]
			if o then
				o.kbT = os.clock()
				flashAt("stars2", o.x, o.y, 5, 0.8, 1.2)
			end
		end
	elseif t == "pzSt" then
		if m.u == Players.LocalPlayer.UserId then
			bubble(mySpr, nil, m.i)
		elseif others[m.u] then
			bubble(others[m.u].spr, nil, m.i)
		end
	elseif t == "pzTop" then
		drawSign(m.top)
	elseif t == "pzRes" then
		bestToday = m.b or bestToday
		C.toast(if m.nb then ("的あて " .. m.s .. " 点！　今日のベスト更新！") else ("的あて " .. m.s .. " 点　（今日のベスト " .. bestToday .. "）"))
	end
end

function M.enter()
	if on then
		return
	end
	on = true
	if not root then
		buildWorld()
		buildHud()
		-- チャット：広場にいる人の頭の上に吹き出し
		pcall(function()
			local TCS = game:GetService("TextChatService")
			table.insert(conns, TCS.MessageReceived:Connect(function(msg)
				if not on or not msg.TextSource then
					return
				end
				local u = msg.TextSource.UserId
				if u == Players.LocalPlayer.UserId then
					bubble(mySpr, msg.Text)
				elseif others[u] then
					bubble(others[u].spr, msg.Text)
				end
			end))
		end)
		table.insert(conns, UIS.InputBegan:Connect(function(input, gp)
			if not on or gp then
				return
			end
			if KEYS[input.KeyCode] then
				held[input.KeyCode] = true
			elseif input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.F then
				throw()
			end
		end))
		table.insert(conns, UIS.InputEnded:Connect(function(input)
			held[input.KeyCode] = nil
		end))
		table.insert(conns, RunService.RenderStepped:Connect(step))
	end
	me.x, me.y, me.f, me.kbT = SPAWN_X, SPAWN_Y, 3, -10
	mySpr = C.newSpr("minato_f_idle1", CH_K, {})
	myTag = nameTag(mySpr, "あなた", Color3.fromRGB(255, 220, 40))
	if hud then
		hud.Enabled = true
	end
	for _, n in HIDE do
		local g = C.pgui:FindFirstChild(n)
		if g and g:IsA("ScreenGui") then
			hidden[n] = g.Enabled
			g.Enabled = false
		end
	end
	game0.on = false
	C.ev:FireServer({ t = "pzIn", c = C.getC() })
end

function M.exit()
	if not on then
		return
	end
	on = false
	C.ev:FireServer({ t = "pzOut" })
	dropOthers()
	if mySpr then
		C.sprKill(mySpr)
		mySpr = nil
	end
	if myTag then
		myTag:Destroy()
		myTag = nil
	end
	if hud then
		hud.Enabled = false
	end
	for n, was in hidden do
		local g = C.pgui:FindFirstChild(n)
		if g and g:IsA("ScreenGui") then
			g.Enabled = was
		end
	end
	table.clear(hidden)
	table.clear(held)
	stick = Vector2.zero
	C.placeCamera()
	C.onExit()
end

function M.isOn(): boolean
	return on
end

function M.init(ctx: any)
	C = ctx
end

return M
