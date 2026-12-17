--!strict
-- 寿司を飛ばして届けろ：クライアント（画面・ゲージ・飛ぶ寿司・カメラ）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("Cfg"))
local Flight = require(Shared:WaitForChild("Flight"))
local ev = RS:WaitForChild("SF") :: RemoteEvent
local me = Players.LocalPlayer
local pgui = me:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera

local YEL = Color3.fromRGB(255, 210, 40)
local NAVY = Color3.fromRGB(30, 36, 70)
local CREAM = Color3.fromRGB(255, 246, 225)
local RED = Color3.fromRGB(225, 60, 55)
local GREEN = Color3.fromRGB(110, 200, 70)

local prof: any = nil
local mode = "idle" -- idle / aim / fly / land

-- ===== 画面 =====
local gui = Instance.new("ScreenGui")
gui.Name = "SF_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = pgui
local ui = Instance.new("Frame")
ui.BackgroundTransparency = 1
ui.Size = UDim2.fromScale(1, 1)
ui.Parent = gui
local uis = Instance.new("UIScale")
uis.Parent = ui
local function fit()
	local vp = cam.ViewportSize
	local k = math.clamp(math.min(vp.X / 900, vp.Y / 500), 0.55, 1.3)
	uis.Scale = k
	ui.Size = UDim2.fromScale(1 / k, 1 / k)
end
fit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o: GuiObject, t: number, col: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = t
	s.Color = col or Color3.fromRGB(25, 20, 30)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
end
local function txt(parent: Instance, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Font = Enum.Font.GothamBlack
	l.TextSize = ts
	l.TextColor3 = col or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.4
	l.Parent = parent
	return l
end
local function btn(parent: Instance, text: string, size: UDim2, pos: UDim2, col: Color3, anchor: Vector2?): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = col
	b.Size = size
	b.Position = pos
	b.AnchorPoint = anchor or Vector2.zero
	b.Parent = parent
	round(b, 16)
	stroke(b, 3)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	g.Rotation = 90
	g.Parent = b
	local l = txt(b, UDim2.fromScale(1, 1), UDim2.new(), 24)
	l.Text = text
	return b, l
end

-- 左上：コインと自己ベスト
local info = Instance.new("Frame")
info.BackgroundColor3 = NAVY
info.BackgroundTransparency = 0.15
info.Size = UDim2.fromOffset(220, 74)
info.Position = UDim2.fromOffset(16, 70)
info.Parent = ui
round(info, 14)
stroke(info, 3)
local coinL = txt(info, UDim2.new(1, -20, 0, 34), UDim2.fromOffset(12, 4), 26, YEL)
coinL.TextXAlignment = Enum.TextXAlignment.Left
local bestL = txt(info, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(12, 40), 17, CREAM)
bestL.TextXAlignment = Enum.TextXAlignment.Left

-- 右：強化
local upF = Instance.new("Frame")
upF.BackgroundTransparency = 1
upF.Size = UDim2.fromOffset(210, 170)
upF.AnchorPoint = Vector2.new(1, 0.5)
upF.Position = UDim2.new(1, -16, 0.5, 0)
upF.Parent = ui
local armB, armL = btn(upF, "", UDim2.fromOffset(210, 76), UDim2.fromOffset(0, 0), Color3.fromRGB(250, 150, 60))
local wasB, wasL = btn(upF, "", UDim2.fromOffset(210, 76), UDim2.fromOffset(0, 88), GREEN)
armL.TextSize, wasL.TextSize = 17, 17
armL.RichText, wasL.RichText = true, true
armB.Activated:Connect(function()
	ev:FireServer({ t = "buy", k = "arm" })
end)
wasB.Activated:Connect(function()
	ev:FireServer({ t = "buy", k = "was" })
end)

-- 下：投げるボタンとゲージ
local mainB, mainL = btn(ui, "投げる！", UDim2.fromOffset(240, 86), UDim2.new(0.5, 0, 1, -24), RED, Vector2.new(0.5, 1))
mainL.TextSize = 32
local gauge = Instance.new("Frame")
gauge.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
gauge.Size = UDim2.fromOffset(360, 30)
gauge.AnchorPoint = Vector2.new(0.5, 1)
gauge.Position = UDim2.new(0.5, 0, 1, -126)
gauge.Visible = false
gauge.Parent = ui
round(gauge, 10)
stroke(gauge, 3)
local good = Instance.new("Frame")
good.BackgroundColor3 = YEL
good.BorderSizePixel = 0
good.AnchorPoint = Vector2.new(0.5, 0)
good.Position = UDim2.fromScale(0.5, 0)
good.Size = UDim2.fromScale(0.4, 1)
good.Parent = gauge
local perfZ = Instance.new("Frame")
perfZ.BackgroundColor3 = GREEN
perfZ.BorderSizePixel = 0
perfZ.AnchorPoint = Vector2.new(0.5, 0)
perfZ.Position = UDim2.fromScale(0.5, 0)
perfZ.Size = UDim2.fromScale(Cfg.PERFECT_ZONE, 1)
perfZ.Parent = gauge
local needle = Instance.new("Frame")
needle.BackgroundColor3 = Color3.new(1, 1, 1)
needle.AnchorPoint = Vector2.new(0.5, 0.5)
needle.Size = UDim2.fromOffset(8, 44)
needle.Position = UDim2.fromScale(0, 0.5)
needle.Parent = gauge
round(needle, 4)
stroke(needle, 2)
local gHint = txt(gauge, UDim2.new(1, 0, 0, 22), UDim2.new(0.5, 0, 0, -30), 17, CREAM, Vector2.new(0.5, 0))
gHint.Text = "まん中で止めると遠くへ！"

-- 上のまん中：飛んでいるきょり
local distL = txt(ui, UDim2.fromOffset(400, 60), UDim2.new(0.5, 0, 0, 60), 48, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
distL.Visible = false
local areaL = txt(ui, UDim2.fromOffset(400, 26), UDim2.new(0.5, 0, 0, 112), 20, YEL, Vector2.new(0.5, 0))
areaL.Visible = false
-- 大きな文字（パーフェクト！など）
local pop = txt(ui, UDim2.fromOffset(600, 70), UDim2.fromScale(0.5, 0.36), 46, YEL, Vector2.new(0.5, 0.5))
pop.TextTransparency = 1
pop.TextStrokeTransparency = 1
local function popText(s: string, col: Color3?)
	pop.Text = s
	pop.TextColor3 = col or YEL
	pop.TextTransparency = 0
	pop.TextStrokeTransparency = 0.2
	pop.Size = UDim2.fromOffset(420, 50)
	TS:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 70) }):Play()
	task.delay(0.9, function()
		if pop.Text == s then
			TS:Create(pop, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

-- 結果
local resF = Instance.new("Frame")
resF.BackgroundColor3 = NAVY
resF.BackgroundTransparency = 0.08
resF.Size = UDim2.fromOffset(380, 200)
resF.AnchorPoint = Vector2.new(0.5, 0.5)
resF.Position = UDim2.fromScale(0.5, 0.45)
resF.Visible = false
resF.Parent = ui
round(resF, 18)
stroke(resF, 4)
local resD = txt(resF, UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 12), 52, Color3.new(1, 1, 1))
local resW = txt(resF, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 76), 20, CREAM)
local resC = txt(resF, UDim2.new(1, -20, 0, 40), UDim2.fromOffset(10, 108), 30, YEL)
local resB = txt(resF, UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 156), 20, Color3.fromRGB(120, 255, 140))

local function draw()
	if not prof then
		coinL.Text = "読み込み中…"
		return
	end
	coinL.Text = "コイン " .. prof.coins
	bestL.Text = "自己ベスト " .. math.floor(prof.best) .. " m"
	if prof.arm >= Cfg.ARM_MAX then
		armL.Text = "うで力 Lv" .. prof.arm .. "\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.armCost(prof.arm)
		armL.Text = "うで力 Lv" .. prof.arm .. " → " .. (prof.arm + 1) .. "\n<font size=\"15\">" .. c .. " コイン</font>"
		armB.BackgroundColor3 = if prof.coins >= c then Color3.fromRGB(250, 150, 60) else Color3.fromRGB(130, 120, 120)
	end
	if prof.was >= Cfg.WAS_MAX then
		wasL.Text = "わさび " .. (prof.was + 1) .. "回\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.wasCost(prof.was)
		wasL.Text = "わさび " .. (prof.was + 1) .. " → " .. (prof.was + 2) .. "回\n<font size=\"15\">" .. c .. " コイン</font>"
		wasB.BackgroundColor3 = if prof.coins >= c then GREEN else Color3.fromRGB(130, 120, 120)
	end
end
draw()

-- ===== 寿司（部品で作る）=====
local function makeSushi(ghost: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Sushi"
	local rice = Instance.new("Part")
	rice.Name = "Rice"
	rice.Size = Vector3.new(2.2, 1.1, 1.3)
	rice.Color = Color3.fromRGB(252, 250, 242)
	rice.Material = Enum.Material.SmoothPlastic
	rice.Anchored, rice.CanCollide, rice.CanQuery, rice.CanTouch = true, false, false, false
	rice.Parent = m
	local neta = Instance.new("Part")
	neta.Name = "Neta"
	neta.Size = Vector3.new(2.6, 0.45, 1.5)
	neta.Color = Color3.fromRGB(215, 40, 60)
	neta.Material = Enum.Material.Glass
	neta.Reflectance = 0.15
	neta.Anchored, neta.CanCollide, neta.CanQuery, neta.CanTouch = true, false, false, false
	neta.Parent = m
	m.PrimaryPart = rice
	if ghost then
		rice.Transparency, neta.Transparency = 0.5, 0.5
	else
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.5, 0)
		a0.Parent = rice
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.5, 0)
		a1.Parent = rice
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.35
		tr.Color = ColorSequence.new(Color3.new(1, 1, 1))
		tr.Transparency = NumberSequence.new(0.3, 1)
		tr.Parent = rice
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Wasabi"
		pe.Color = ColorSequence.new(Color3.fromRGB(140, 220, 60))
		pe.Size = NumberSequence.new(1.2, 0)
		pe.Speed = NumberRange.new(10, 20)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 0
		pe.Parent = rice
	end
	m.Parent = workspace
	return m
end

local function placeSushi(m: Model, x: number, y: number, spin: number)
	local cf = CFrame.new(x, y, 0) * CFrame.Angles(0, 0, spin)
	local rice = m:FindFirstChild("Rice") :: Part
	local neta = m:FindFirstChild("Neta") :: Part
	rice.CFrame = cf
	neta.CFrame = cf * CFrame.new(0, 0.75, 0)
end

-- お客さんのキャッチ
local function custModel(i: number): Model?
	local w = workspace:FindFirstChild("SF_World")
	local f = w and w:FindFirstChild("Cust")
	return f and f:FindFirstChild("c" .. i) :: Model?
end
local function custEat(i: number, perfect: boolean)
	local m = custModel(i)
	local head = m and m:FindFirstChild("Head") :: BasePart?
	if not m or not head then
		return
	end
	local mouth = m:FindFirstChild("Mouth") :: BasePart?
	if mouth then
		local s0 = mouth.Size
		mouth.Size = Vector3.new(s0.X, 0.9, 1.1)
		task.delay(0.35, function()
			mouth.Size = s0
		end)
	end
	-- 頭・目・口をいっしょにぴょんぴょん
	for _, pt in m:GetChildren() do
		if pt:IsA("BasePart") and pt.Position.Y > 3 then
			local c0 = pt.CFrame
			TS:Create(pt, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true), { CFrame = c0 + Vector3.new(0, 0.6, 0) }):Play()
		end
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = head
	bb.Parent = head
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = if perfect then 30 else 24
	l.TextColor3 = if perfect then YEL else Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.1
	l.Text = if perfect then "おいしい！！" else "いただきます！"
	l.Parent = bb
	task.delay(2, function()
		bb:Destroy()
	end)
end

-- かさがぽよんと跳ねる
local function bounceFx(i: number)
	local w = workspace:FindFirstChild("SF_World")
	local f = w and w:FindFirstChild("Bouncers")
	local top = f and f:FindFirstChild("b" .. i) :: BasePart?
	if top then
		local s0 = top.Size
		top.Size = Vector3.new(s0.X * 0.5, s0.Y * 1.2, s0.Z * 1.2)
		TS:Create(top, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Size = s0 }):Play()
	end
end

-- ===== 自分の投げ =====
local gPhase = 0
local gVal = 0.5
local st: Flight.State? = nil
local taps: { number } = {}
local tapReq = false
local acc = 0
local sushi: Model? = nil
local spin = 0
local camPos = Vector3.zero
local lastRes: any = nil

local function setIdle()
	mode = "idle"
	gauge.Visible = false
	distL.Visible = false
	areaL.Visible = false
	resF.Visible = false
	mainL.Text = "投げる！"
	mainB.BackgroundColor3 = RED
	upF.Visible = true
	if sushi then
		sushi:Destroy()
		sushi = nil
	end
	cam.CameraType = Enum.CameraType.Custom
end

local function startAim()
	if not prof or mode ~= "idle" then
		return
	end
	mode = "aim"
	gPhase = 0
	gauge.Visible = true
	upF.Visible = false
	mainL.Text = "とめる！"
	mainB.BackgroundColor3 = YEL
	sushi = makeSushi(false)
	placeSushi(sushi :: Model, Cfg.LAUNCH.X, Cfg.LAUNCH.Y, 0)
	cam.CameraType = Enum.CameraType.Scriptable
	camPos = Vector3.new(-16, 11, 20)
	cam.CFrame = CFrame.lookAt(camPos, Vector3.new(30, 5, 0))
end

local function launch()
	mode = "fly"
	gauge.Visible = false
	st = Flight.new(prof.arm, prof.was, gVal)
	taps = {}
	tapReq = false
	acc = 0
	spin = 0
	distL.Visible = true
	areaL.Visible = true
	mainB.BackgroundColor3 = GREEN
	mainL.Text = "わさび ×" .. (prof.was + 1)
	if (st :: Flight.State).perfect then
		popText("パーフェクト！")
	end
end

local function landed()
	local s = st :: Flight.State
	mode = "land"
	local r = Flight.finish(s)
	mainL.Text = "…"
	mainB.BackgroundColor3 = Color3.fromRGB(130, 120, 120)
	if r.cust then
		custEat(r.cust, r.catchPerfect)
		if sushi then
			sushi:Destroy()
			sushi = nil
		end
	end
	ev:FireServer({ t = "throw", g = gVal, taps = taps })
	-- 結果が来なかったときのため
	local myRes = lastRes
	task.delay(5, function()
		if mode == "land" and lastRes == myRes then
			setIdle()
		end
	end)
end

local function onMain()
	if mode == "idle" then
		startAim()
	elseif mode == "aim" then
		launch()
	elseif mode == "fly" then
		tapReq = true
	end
end
mainB.Activated:Connect(onMain)
UIS.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
		onMain()
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if mode == "aim" then
		gPhase += dt * 1.5
		gVal = 1 - math.abs((gPhase % 2) - 1)
		needle.Position = UDim2.fromScale(gVal, 0.5)
	elseif mode == "fly" and st then
		local s = st :: Flight.State
		acc += math.min(dt, 0.1)
		while acc >= Flight.DT and not s.done do
			acc -= Flight.DT
			local used, hit = Flight.step(s, tapReq)
			tapReq = false
			if used then
				table.insert(taps, s.frame)
				local left = s.was - s.used
				mainL.Text = "わさび ×" .. left
				if left <= 0 then
					mainB.BackgroundColor3 = Color3.fromRGB(130, 120, 120)
				end
				popText("わさびブースト！", GREEN)
				local rice = sushi and (sushi :: Model):FindFirstChild("Rice")
				local pe = rice and rice:FindFirstChild("Wasabi")
				if pe and pe:IsA("ParticleEmitter") then
					pe:Emit(30)
				end
			end
			if hit then
				bounceFx(hit)
				popText("ぽよーん！", Color3.fromRGB(255, 150, 200))
			end
		end
		spin -= dt * 9
		if sushi then
			placeSushi(sushi :: Model, s.x, s.y, if s.done then 0 else spin)
		end
		distL.Text = math.floor(math.max(0, s.x - Cfg.LAUNCH.X)) .. " m"
		areaL.Text = (Cfg.areaAt(s.x)).name
		-- カメラ：横から追いかける
		local want = Vector3.new(s.x - 16, math.max(s.y + 6, 8), 34 + math.min(s.y * 0.4, 30))
		camPos = camPos:Lerp(want, math.min(1, dt * 5))
		cam.CFrame = CFrame.lookAt(camPos, Vector3.new(s.x + 8, s.y * 0.8 + 2, 0))
		if s.done then
			landed()
		end
	end
end)

local function showRes(m: any)
	lastRes = m
	resF.Visible = true
	resD.Text = math.floor(m.dist) .. " m"
	if m.cust then
		local who = Cfg.custWho(m.cust)
		resW.Text = who.n .. "がキャッチ！" .. (if m.cp then "　ぴったり ×2" else "")
	else
		resW.Text = "とどかなかった…"
	end
	resC.Text = "+" .. (m.dc + m.pay) .. " コイン"
	resB.Text = if m.nb then "自己ベスト更新！" else ""
	resF.Size = UDim2.fromOffset(300, 160)
	TS:Create(resF, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 200) }):Play()
	task.delay(2.6, function()
		if lastRes == m and mode == "land" then
			setIdle()
		end
	end)
end

-- ===== ほかの人の投げ（同じ手順で飛ばす）=====
local function replay(m: any)
	local s = Flight.new(m.arm or 0, m.was or 0, m.g or 0.5)
	local set: { [number]: boolean } = {}
	for _, f in (m.taps or {}) do
		set[f] = true
	end
	local sm = makeSushi(true)
	local a = 0
	local sp = 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		a += math.min(dt, 0.1)
		while a >= Flight.DT and not s.done do
			a -= Flight.DT
			local _, hit = Flight.step(s, set[s.frame + 1] == true)
			if hit then
				bounceFx(hit)
			end
		end
		sp -= dt * 9
		placeSushi(sm, s.x, s.y, sp)
		if s.done then
			conn:Disconnect()
			if m.cust then
				custEat(m.cust, false)
			end
			task.delay(0.2, function()
				sm:Destroy()
			end)
		end
	end)
end

ev.OnClientEvent:Connect(function(m: any)
	if type(m) ~= "table" then
		return
	end
	if m.t == "data" then
		prof = m.p
		draw()
	elseif m.t == "res" then
		showRes(m)
	elseif m.t == "other" then
		replay(m)
	end
end)

setIdle()
