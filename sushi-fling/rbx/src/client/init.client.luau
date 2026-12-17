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
local IMG = require(Shared:WaitForChild("Img"))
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
local function img(parent: Instance, name: string, size: UDim2, pos: UDim2, anchor: Vector2?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = IMG[name] or ""
	i.ScaleType = Enum.ScaleType.Fit
	i.Size = size
	i.Position = pos
	i.AnchorPoint = anchor or Vector2.zero
	i.Parent = parent
	return i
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
info.Size = UDim2.fromOffset(220, 100)
info.Position = UDim2.fromOffset(16, 70)
info.Parent = ui
round(info, 14)
stroke(info, 3)
img(info, "icCoin", UDim2.fromOffset(34, 34), UDim2.fromOffset(8, 4))
img(info, "icTrophy", UDim2.fromOffset(26, 26), UDim2.fromOffset(12, 42))
local coinL = txt(info, UDim2.new(1, -56, 0, 34), UDim2.fromOffset(48, 4), 26, YEL)
coinL.TextXAlignment = Enum.TextXAlignment.Left
local bestL = txt(info, UDim2.new(1, -56, 0, 26), UDim2.fromOffset(48, 42), 17, CREAM)
bestL.TextXAlignment = Enum.TextXAlignment.Left
local incL = txt(info, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(12, 70), 17, GREEN)
incL.TextXAlignment = Enum.TextXAlignment.Left
local incN = 0

local updateLane: () -> () = function() end

-- 右：強化
local upF = Instance.new("Frame")
upF.BackgroundTransparency = 1
upF.Size = UDim2.fromOffset(450, 194)
upF.AnchorPoint = Vector2.new(0.5, 0.5)
upF.Position = UDim2.fromScale(0.5, 0.4)
upF.Visible = false
upF.Parent = ui
local upT = txt(upF, UDim2.new(1, 0, 0, 34), UDim2.new(), 26, YEL)
upT.Text = "強化屋"
upT.TextStrokeTransparency = 0
local function card(x: number, y: number, icon: string): (ImageButton, TextLabel)
	local b = Instance.new("ImageButton")
	b.BackgroundTransparency = 1
	b.Image = IMG.pnWood or ""
	b.ScaleType = Enum.ScaleType.Stretch
	b.Size = UDim2.fromOffset(220, 74)
	b.Position = UDim2.fromOffset(x, y + 40)
	b.Parent = upF
	img(b, icon, UDim2.fromOffset(46, 46), UDim2.new(0, 14, 0.5, 0), Vector2.new(0, 0.5))
	local l = txt(b, UDim2.new(1, -78, 1, -10), UDim2.fromOffset(68, 5), 17, Color3.fromRGB(80, 45, 20))
	l.TextStrokeTransparency = 1
	l.RichText = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	return b, l
end
local armB, armL = card(0, 0, "icArm")
local wasB, wasL = card(230, 0, "btnWasabi")
local laneB, laneL = card(0, 80, "n_salmon")
local gateB, gateL = card(230, 80, "icPin")
laneB.Activated:Connect(function()
	ev:FireServer({ t = "buy", k = "lane" })
end)
gateB.Activated:Connect(function()
	ev:FireServer({ t = "buy", k = "gate" })
end)
armB.Activated:Connect(function()
	ev:FireServer({ t = "buy", k = "arm" })
end)
wasB.Activated:Connect(function()
	ev:FireServer({ t = "buy", k = "was" })
end)

-- 下：投げるボタンとゲージ
local mainB = Instance.new("ImageButton")
mainB.BackgroundTransparency = 1
mainB.Image = IMG.btnThrow or ""
mainB.ScaleType = Enum.ScaleType.Fit
mainB.Size = UDim2.fromOffset(130, 134)
mainB.AnchorPoint = Vector2.new(0.5, 1)
mainB.Position = UDim2.new(0.5, 0, 1, -44)
mainB.Parent = ui
local mainL = txt(mainB, UDim2.fromOffset(240, 34), UDim2.new(0.5, 0, 1, 2), 28, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
mainL.Text = "投げる！"
mainL.TextStrokeTransparency = 0
local function mainLook(name: string, dim: boolean)
	mainB.Image = IMG[name] or ""
	mainB.ImageColor3 = if dim then Color3.fromRGB(120, 120, 120) else Color3.new(1, 1, 1)
end
local gauge = Instance.new("Frame")
gauge.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
gauge.Size = UDim2.fromOffset(360, 30)
gauge.AnchorPoint = Vector2.new(0.5, 1)
gauge.Position = UDim2.new(0.5, 0, 1, -210)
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
local gFrame = img(gauge, "pnGauge", UDim2.new(1, 44, 1, 34), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
gFrame.ScaleType = Enum.ScaleType.Stretch
gFrame.ZIndex = 0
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
gHint.Position = UDim2.new(0.5, 0, 0, -44)

-- 上のまん中：飛んでいるきょり
local distL = txt(ui, UDim2.fromOffset(400, 60), UDim2.new(0.5, 0, 0, 60), 48, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
distL.Visible = false
img(distL, "icPin", UDim2.fromOffset(34, 46), UDim2.new(0.5, -130, 0.5, 0), Vector2.new(0, 0.5))
local areaL = txt(ui, UDim2.fromOffset(400, 26), UDim2.new(0.5, 0, 0, 112), 20, YEL, Vector2.new(0.5, 0))
areaL.Visible = false
-- 大きな文字（パーフェクト！など）
local pop = txt(ui, UDim2.fromOffset(600, 70), UDim2.fromScale(0.5, 0.36), 46, YEL, Vector2.new(0.5, 0.5))
pop.TextTransparency = 1
pop.TextStrokeTransparency = 1
local popFx = img(ui, "fxSpark", UDim2.fromOffset(200, 200), UDim2.fromScale(0.5, 0.36), Vector2.new(0.5, 0.5))
popFx.ZIndex = 0
popFx.ImageTransparency = 1
local function popText(s: string, col: Color3?, fx: string?)
	if fx then
		popFx.Image = IMG[fx] or ""
		popFx.ImageTransparency = 0
		popFx.Size = UDim2.fromOffset(120, 120)
		popFx.Rotation = math.random(-20, 20)
		TS:Create(popFx, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(260, 260) }):Play()
		task.delay(0.6, function()
			TS:Create(popFx, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
		end)
	end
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
local resF = Instance.new("ImageLabel")
resF.BackgroundTransparency = 1
resF.Image = IMG.pnNoren or ""
resF.ScaleType = Enum.ScaleType.Stretch
resF.Size = UDim2.fromOffset(380, 260)
resF.AnchorPoint = Vector2.new(0.5, 0.5)
resF.Position = UDim2.fromScale(0.5, 0.45)
resF.Visible = false
resF.Parent = ui
local rib = img(resF, "ribbon", UDim2.new(1, 40, 0, 84), UDim2.new(0.5, 0, 0, -30), Vector2.new(0.5, 0))
rib.ScaleType = Enum.ScaleType.Stretch
rib.ZIndex = 2
local resD = txt(rib, UDim2.new(1, 0, 0.7, 0), UDim2.fromScale(0, 0.05), 44, Color3.new(1, 1, 1))
resD.ZIndex = 3
local DARK = Color3.fromRGB(60, 40, 30)
local resW = txt(resF, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0.42, 0), 20, DARK)
local resC = txt(resF, UDim2.new(1, -40, 0, 40), UDim2.new(0, 20, 0.56, 0), 32, Color3.fromRGB(220, 130, 20))
local resB = txt(resF, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0.74, 0), 20, Color3.fromRGB(40, 150, 60))
-- もらったネタ（のれんの下）
local netaRow = Instance.new("Frame")
netaRow.BackgroundTransparency = 1
netaRow.Size = UDim2.new(1, 0, 0, 48)
netaRow.Position = UDim2.new(0, 0, 1, 6)
netaRow.Parent = resF
local nrl = Instance.new("UIListLayout")
nrl.FillDirection = Enum.FillDirection.Horizontal
nrl.HorizontalAlignment = Enum.HorizontalAlignment.Center
nrl.Padding = UDim.new(0, 10)
nrl.Parent = netaRow
for _, l in { resW, resC, resB } do
	l.TextStrokeTransparency = 1
end

local function draw()
	if not prof or not prof.gate then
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
		armB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	if prof.was >= Cfg.WAS_MAX then
		wasL.Text = "わさび " .. (prof.was + 1) .. "回\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.wasCost(prof.was)
		wasL.Text = "わさび " .. (prof.was + 1) .. " → " .. (prof.was + 2) .. "回\n<font size=\"15\">" .. c .. " コイン</font>"
		wasB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	local plates = Cfg.LANE_START + prof.lane
	if prof.lane >= Cfg.LANE_MAX then
		laneL.Text = "レーンの皿 " .. plates .. "まい\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.laneCost(prof.lane)
		laneL.Text = "レーンの皿 " .. plates .. " → " .. (plates + 1) .. "\n<font size=\"15\">" .. c .. " コイン</font>"
		laneB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	if prof.gate >= #Cfg.AREAS then
		gateL.Text = "ゲート\n<font size=\"15\">ぜんぶ開いた！</font>"
	else
		local c = Cfg.GATE_COST[prof.gate + 1]
		gateL.Text = Cfg.AREAS[prof.gate + 1].name .. "へのゲート\n<font size=\"15\">" .. c .. " コイン</font>"
		gateB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	incL.Text = "回転レーン +" .. incN .. " / 秒"
	-- 開けたゲートは通れる（見えなくする）
	local w = workspace:FindFirstChild("SF_World")
	local gf = w and w:FindFirstChild("Gates")
	if gf then
		for i = 2, #Cfg.AREAS do
			local g = gf:FindFirstChild("g" .. i)
			if g then
				for _, nm in { "Barrier", "Lock" } do
					local b = g:FindFirstChild(nm)
					if b and b:IsA("BasePart") then
						b.LocalTransparencyModifier = if i <= prof.gate then 1 else 0
						for _, d in b:GetChildren() do
							if d:IsA("SurfaceGui") then
								d.Enabled = i > prof.gate
							end
						end
					end
				end
			end
		end
	end
	updateLane()
end
draw()

-- ===== 寿司（部品で作る）=====
-- ネタごとの見た目（色・のりを巻くか）
type Look = { c: Color3, rice: Color3?, nori: boolean?, mat: Enum.Material?, small: boolean? }
local LOOK: { [string]: Look } = {
	tamago = { c = Color3.fromRGB(250, 210, 70), mat = Enum.Material.SmoothPlastic },
	kappa = { c = Color3.fromRGB(110, 180, 60), nori = true, small = true },
	inari = { c = Color3.fromRGB(190, 125, 55), rice = Color3.fromRGB(200, 135, 65), mat = Enum.Material.SmoothPlastic },
	salmon = { c = Color3.fromRGB(250, 130, 80) },
	ebi = { c = Color3.fromRGB(255, 120, 90) },
	ika = { c = Color3.fromRGB(245, 245, 238) },
	maguro = { c = Color3.fromRGB(215, 40, 60) },
	hamachi = { c = Color3.fromRGB(245, 195, 175) },
	tako = { c = Color3.fromRGB(175, 50, 80) },
	otoro = { c = Color3.fromRGB(245, 150, 165) },
	uni = { c = Color3.fromRGB(240, 170, 40), nori = true, small = true },
	ikura = { c = Color3.fromRGB(245, 90, 30), nori = true, small = true, mat = Enum.Material.Neon },
}
local function faceGui(p: BasePart, face: Enum.NormalId, ghost: boolean)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 100
	sg.Parent = p
	local fi = Instance.new("ImageLabel")
	fi.Name = "Face"
	fi.BackgroundTransparency = 1
	fi.Image = IMG.face1 or ""
	fi.ScaleType = Enum.ScaleType.Fit
	fi.AnchorPoint = Vector2.new(0.5, 0.5)
	fi.Position = UDim2.fromScale(0.5, 0.52)
	fi.Size = UDim2.fromScale(0.92, 0.92)
	fi.ImageTransparency = if ghost then 0.5 else 0
	fi.Parent = sg
end
local function makeSushi(ghost: boolean, id: string?, bothSides: boolean?): Model
	local lk = LOOK[id or "maguro"] or LOOK.maguro
	local m = Instance.new("Model")
	m.Name = "Sushi"
	local rice = Instance.new("Part")
	rice.Name = "Rice"
	rice.Size = Vector3.new(2.8, 1.4, 1.6)
	rice.Color = lk.rice or Color3.fromRGB(252, 250, 242)
	rice.Material = Enum.Material.SmoothPlastic
	rice.Anchored, rice.CanCollide, rice.CanQuery, rice.CanTouch = true, false, false, false
	rice.Parent = m
	local neta = Instance.new("Part")
	neta.Name = "Neta"
	neta.Size = if lk.small then Vector3.new(2.5, 0.5, 1.3) else Vector3.new(3.3, 0.55, 1.8)
	neta.Color = lk.c
	neta.Material = lk.mat or Enum.Material.Glass
	neta.Reflectance = 0.15
	neta.Anchored, neta.CanCollide, neta.CanQuery, neta.CanTouch = true, false, false, false
	neta.Parent = m
	m.PrimaryPart = rice
	-- のり（軍艦・巻き）：顔はのりの上に
	local facePart: BasePart = rice
	if lk.nori then
		local nori = Instance.new("Part")
		nori.Name = "Nori"
		nori.Size = Vector3.new(2.9, 1.5, 1.7)
		nori.Color = Color3.fromRGB(35, 50, 35)
		nori.Material = Enum.Material.SmoothPlastic
		nori.Anchored, nori.CanCollide, nori.CanQuery, nori.CanTouch = true, false, false, false
		nori.Parent = m
		facePart = nori
	end
	-- 顔（カメラのある +Z 側。レーンでは両側）
	faceGui(facePart, Enum.NormalId.Back, ghost)
	if bothSides then
		faceGui(facePart, Enum.NormalId.Front, ghost)
	end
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
	neta.CFrame = cf * CFrame.new(0, 0.95, 0)
	local nori = m:FindFirstChild("Nori") :: Part?
	if nori then
		nori.CFrame = cf * CFrame.new(0, 0.05, 0)
	end
end

-- 寿司の顔：base はふだんの顔。1 のときだけまばたきする。flash は少しの間だけ別の顔
type FaceSt = { imgs: { ImageLabel }, base: number, tmp: number, tmpT: number, nextBlink: number }
local faces: { [Instance]: FaceSt } = {}
-- 顔の絵をまばたきさせる（key が消えたら終わり）
local function regFace(key: Instance, imgs: { ImageLabel }): FaceSt
	local st: FaceSt = { imgs = imgs, base = 1, tmp = 0, tmpT = 0, nextBlink = os.clock() + 0.5 + math.random() * 3 }
	faces[key] = st
	key.Destroying:Connect(function()
		faces[key] = nil
	end)
	return st
end
local function faceOf(m: Model): FaceSt?
	local f = faces[m]
	if f then
		return f
	end
	local imgs = {}
	for _, d in m:GetDescendants() do
		if d.Name == "Face" and d:IsA("ImageLabel") then
			table.insert(imgs, d)
		end
	end
	if #imgs == 0 then
		return nil
	end
	return regFace(m, imgs)
end
local function setFace(m: Model?, n: number)
	local f = m and faceOf(m)
	if f then
		f.base = n
	end
end
local function flashFace(m: Model?, n: number, dur: number)
	local f = m and faceOf(m)
	if f then
		f.tmp, f.tmpT = n, os.clock() + dur
	end
end
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, f in faces do
		local n = f.base
		if f.tmp > 0 and t < f.tmpT then
			n = f.tmp
		elseif n == 1 then
			-- まばたき：開く → 半分 → 閉じる → 半分 → 開く
			local k = t - f.nextBlink
			if k >= 0 then
				n = if k < 0.05 then 2 elseif k < 0.11 then 3 elseif k < 0.16 then 2 else 1
				if k >= 0.16 then
					f.nextBlink = t + 2 + math.random() * 2.5
				end
			end
		end
		local want = IMG["face" .. n] or ""
		for _, im in f.imgs do
			if im.Image ~= want then
				im.Image = want
			end
		end
	end
end)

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
	-- 顔がぴょんぴょん
	local av = m:FindFirstChild("Av") :: Model?
	if av then
		-- アバターがぴょんと跳ねる
		local base = av:GetPivot()
		local v = Instance.new("NumberValue")
		v.Changed:Connect(function(h)
			av:PivotTo(base + Vector3.new(0, h, 0))
		end)
		TS:Create(v, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, if perfect then 3 else 1, true), { Value = 2.2 }):Play()
		task.delay(1.5, function()
			av:PivotTo(base)
			v:Destroy()
		end)
	end
	local fb = head:FindFirstChild("FaceBB")
	if fb and fb:IsA("BillboardGui") and fb.Enabled then
		TS:Create(fb, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true), { StudsOffset = Vector3.new(0, 0.8, 0), Size = UDim2.fromScale(4, 4) }):Play()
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
local prevX, prevY = 0, 0
local camY = 0
local sushi: Model? = nil
local spin = 0
local camPos = Vector3.zero
local lastRes: any = nil

local function setIdle()
	mainB.AnchorPoint = Vector2.new(0.5, 1)
	mainB.Position = UDim2.new(0.5, 0, 1, -44)
	mode = "idle"
	gauge.Visible = false
	distL.Visible = false
	areaL.Visible = false
	resF.Visible = false
	mainL.Text = "投げる！"
	mainLook("btnThrow", false)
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
	mainLook("btnThrow", false)
	sushi = makeSushi(false)
	placeSushi(sushi :: Model, Cfg.LAUNCH.X, Cfg.LAUNCH.Y, 0)
	cam.CameraType = Enum.CameraType.Scriptable
	camPos = Vector3.new(-5, 8.5, 12)
	cam.CFrame = CFrame.lookAt(camPos, Vector3.new(4, 6, 0))
end

local function launch()
	mode = "fly"
	gauge.Visible = false
	st = Flight.new(prof.arm, prof.was, gVal, Cfg.gateX(prof.gate or 1))
	prevX, prevY = Cfg.LAUNCH.X, Cfg.LAUNCH.Y
	camY = camPos.Y
	taps = {}
	tapReq = false
	acc = 0
	spin = 0
	distL.Visible = true
	areaL.Visible = true
	mainLook("btnWasabi", false)
	mainL.Text = "わさび ×" .. (prof.was + 1)
	-- 飛んでいるあいだは わさびボタンを右下へ（寿司が見えるように）
	mainB.AnchorPoint = Vector2.new(1, 1)
	mainB.Position = UDim2.new(1, -170, 1, -40)
	setFace(sushi, 4)
	if (st :: Flight.State).perfect then
		popText("パーフェクト！", nil, "fxSpark")
		flashFace(sushi, 6, 0.9)
	end
end

local function landed()
	local s = st :: Flight.State
	mode = "land"
	local r = Flight.finish(s)
	mainL.Text = "…"
	mainLook("btnWasabi", true)
	if r.cust then
		custEat(r.cust, r.catchPerfect)
		if sushi then
			sushi:Destroy()
			sushi = nil
		end
	else
		setFace(sushi, 8)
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
			prevX, prevY = s.x, s.y
			local used, hit = Flight.step(s, tapReq)
			tapReq = false
			if used then
				table.insert(taps, s.frame)
				local left = s.was - s.used
				mainL.Text = "わさび ×" .. left
				if left <= 0 then
					mainLook("btnWasabi", true)
				end
				popText("わさびブースト！", GREEN, "fxSplash")
				flashFace(sushi, 7, 0.6)
				local rice = sushi and (sushi :: Model):FindFirstChild("Rice")
				local pe = rice and rice:FindFirstChild("Wasabi")
				if pe and pe:IsA("ParticleEmitter") then
					pe:Emit(30)
				end
			end
			if hit then
				bounceFx(hit)
				popText("ぽよーん！", Color3.fromRGB(255, 150, 200))
				flashFace(sushi, 5, 0.5)
			end
		end
		-- 60 コマの計算のあいだを なめらかにつなぐ（カメラのガタガタ防止）
		local a = if s.done then 1 else math.clamp(acc / Flight.DT, 0, 1)
		local rx = prevX + (s.x - prevX) * a
		local ry = prevY + (s.y - prevY) * a
		spin += dt
		if sushi then
			-- くるくる回すと顔が見えないので、ゆらゆら傾けるだけ（上がるときは上向き）
			local tilt = math.clamp(s.vy / 60, -0.5, 0.5) + math.sin(spin * 7) * 0.15
			placeSushi(sushi :: Model, rx, ry, if s.done then 0 else tilt)
		end
		distL.Text = math.floor(math.max(0, s.x - Cfg.LAUNCH.X)) .. " m"
		areaL.Text = (Cfg.areaAt(s.x)).name
		-- カメラ：横から追いかける
		-- 横はぴったり付いていき、高さだけふんわり
		-- 寿司が画面のまん中より少し上に来るように（下のボタンに隠れない）
		local k = 1 - math.exp(-dt * 12)
		camY += (ry + 2.5 - camY) * k
		camPos = Vector3.new(rx - 6, camY, 13)
		cam.CFrame = CFrame.lookAt(camPos, Vector3.new(rx + 3, ry - 0.8, 0))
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
		local cm = custModel(m.cust)
		local nm = cm and cm:GetAttribute("N")
		resW.Text = (if type(nm) == "string" then nm else who.n) .. "がキャッチ！" .. (if m.cp then "　ぴったり ×2" else "")
	else
		resW.Text = "とどかなかった…"
	end
	resC.Text = "+" .. (m.dc + m.pay) .. " コイン"
	resB.Text = if m.nb then "自己ベスト更新！" elseif m.gate then "ゲートにゴン！ コインで開けよう" else ""
	for _, c in netaRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for _, id in (m.got or {}) do
		local nt = Cfg.NETA_BY[id]
		if nt then
			local f = Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.Size = UDim2.fromOffset(110, 44)
			f.Parent = netaRow
			img(f, "n_" .. id, UDim2.fromOffset(44, 44), UDim2.new())
			local l = txt(f, UDim2.new(1, -46, 1, 0), UDim2.fromOffset(46, 0), 15, CREAM)
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Text = nt.n .. "\nゲット！"
		end
	end
	resF.Size = UDim2.fromOffset(300, 160)
	TS:Create(resF, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 200) }):Play()
	if m.gate then
		popText("ゴン！", RED)
	end
	task.delay(2.6, function()
		if lastRes == m and mode == "land" then
			setIdle()
		end
	end)
end

-- ===== ほかの人の投げ（同じ手順で飛ばす）=====
local function replay(m: any)
	local s = Flight.new(m.arm or 0, m.was or 0, m.g or 0.5, m.gx)
	local set: { [number]: boolean } = {}
	for _, f in (m.taps or {}) do
		set[f] = true
	end
	local sm = makeSushi(true)
	setFace(sm, 4)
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

-- ===== 回転レーン（広場：自分の店）=====
local LANE_C = Vector3.new(-30, 0, 20)
local LANE_L, LANE_R = 20, 2.4
local laneF = Instance.new("Folder")
laneF.Name = "SF_Lane"
laneF.Parent = workspace
local function lpart(size: Vector3, cf: CFrame, col: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Parent = laneF
	return p
end
do
	local wood = Color3.fromRGB(196, 150, 100)
	local base = lpart(Vector3.new(LANE_L + 2 * LANE_R + 3, 3, 2 * LANE_R + 3), CFrame.new(LANE_C + Vector3.new(0, 1.5, 0)), wood)
	base.CanCollide = true
	lpart(Vector3.new(LANE_L + 2 * LANE_R + 1.6, 0.3, 2 * LANE_R + 1.6), CFrame.new(LANE_C + Vector3.new(0, 3.15, 0)), Color3.fromRGB(70, 70, 80))
	lpart(Vector3.new(LANE_L, 0.8, 2 * LANE_R - 2.2), CFrame.new(LANE_C + Vector3.new(0, 3.5, 0)), Color3.fromRGB(230, 200, 160))
	-- いす
	for x = -10, 10, 4 do
		for _, dz in { -1, 1 } do
			local st0 = lpart(Vector3.new(0.6, 2, 2), CFrame.new(LANE_C + Vector3.new(x, 1, dz * (LANE_R + 3.2))) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 50, 50), Enum.PartType.Cylinder)
			st0.CanCollide = true
		end
	end
end
local laneSign = Instance.new("BillboardGui")
laneSign.Size = UDim2.fromOffset(260, 70)
laneSign.StudsOffsetWorldSpace = LANE_C + Vector3.new(0, 9, 0)
laneSign.LightInfluence = 0
laneSign.MaxDistance = 120
laneSign.Parent = laneF
local lsT = txt(laneSign, UDim2.fromScale(1, 1), UDim2.new(), 26, YEL)
lsT.TextStrokeTransparency = 0
local function lanePos(u: number): Vector3
	local P = 2 * LANE_L + 2 * math.pi * LANE_R
	local d = (u % 1) * P
	local hl = LANE_L / 2
	if d < LANE_L then
		return LANE_C + Vector3.new(-hl + d, 3.45, LANE_R)
	end
	d -= LANE_L
	if d < math.pi * LANE_R then
		local a = d / LANE_R
		return LANE_C + Vector3.new(hl + math.sin(a) * LANE_R, 3.45, math.cos(a) * LANE_R)
	end
	d -= math.pi * LANE_R
	if d < LANE_L then
		return LANE_C + Vector3.new(hl - d, 3.45, -LANE_R)
	end
	d -= LANE_L
	local a = d / LANE_R
	return LANE_C + Vector3.new(-hl - math.sin(a) * LANE_R, 3.45, -math.cos(a) * LANE_R)
end
type Plate = { p: BasePart, bb: BillboardGui?, u: number, s: Model?, bump: number }
local plates: { Plate } = {}
local laneKey = ""
local laneU = 0
local function floatTxt(at: BasePart, s0: string)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 40)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = at
	bb.Parent = laneF
	local l = txt(bb, UDim2.fromScale(1, 1), UDim2.new(), 26, YEL)
	l.TextStrokeTransparency = 0
	l.Text = s0
	TS:Create(bb, TweenInfo.new(0.8), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
	TS:Create(l, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.8, function()
		bb:Destroy()
	end)
end
updateLane = function()
	if not prof or not prof.inv then
		return
	end
	local list = Cfg.laneList(prof.inv, prof.lane)
	local n = Cfg.LANE_START + prof.lane
	local key = table.concat(list, ",") .. "/" .. n
	lsT.Text = "回転レーン  +" .. Cfg.income(prof.inv, prof.lane) .. " / 秒"
	if key == laneKey then
		return
	end
	laneKey = key
	for _, pl in plates do
		pl.p:Destroy()
		if pl.s then
			pl.s:Destroy()
		end
		if pl.bb then
			pl.bb:Destroy()
		end
	end
	plates = {}
	for i = 1, n do
		local id = list[i]
		local p = lpart(Vector3.new(0.25, 2.2, 2.2), CFrame.new(), if id then Color3.new(1, 1, 1) else Color3.fromRGB(200, 200, 200), Enum.PartType.Cylinder)
		local pl: Plate = { p = p, bb = nil, u = (i - 1) / n, s = nil, bump = 0 }
		if id then
			local nt = Cfg.NETA_BY[id]
			-- 顔つきの 3D 寿司（両側に顔）
			local sm = makeSushi(true, id, true)
			for _, d in sm:GetDescendants() do
				if d:IsA("BasePart") then
					d.Transparency = 0
				elseif d:IsA("ImageLabel") then
					d.ImageTransparency = 0
				end
			end
			placeSushi(sm, 0, 0, 0)
			sm:ScaleTo(0.55)
			sm.Parent = laneF
			pl.s = sm
			setFace(sm, 1)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(2.4, 2.4)
			bb.StudsOffset = Vector3.new(0, 0.6, 0)
			bb.LightInfluence = 0
			bb.MaxDistance = 90
			bb.Active = true
			bb.Adornee = p
			bb.ResetOnSpawn = false
			bb.Parent = pgui
			local b = Instance.new("ImageButton")
			b.BackgroundTransparency = 1
			b.Size = UDim2.fromScale(1, 1)
			b.Image = ""
			b.Parent = bb
			b.Activated:Connect(function()
				ev:FireServer({ t = "tap", id = id })
				floatTxt(p, "+" .. (nt.inc * Cfg.TAP_MUL))
				pl.bump = 1
				flashFace(sm, if math.random() < 0.5 then 4 else 6, 0.6)
			end)
			pl.bb = bb
		end
		table.insert(plates, pl)
	end
end
RunService.Heartbeat:Connect(function(dt)
	laneU += dt * 0.035
	for _, pl in plates do
		local pos = lanePos(laneU + pl.u)
		pl.p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		if pl.s then
			-- つつくとぴょんと跳ねる
			pl.bump = math.max(0, pl.bump - dt * 3)
			local h = math.sin(pl.bump * math.pi) * 1.2
			pl.s:PivotTo(CFrame.new(pos + Vector3.new(0, 0.51 + h, 0)) * CFrame.Angles(0, 0, math.sin(pl.bump * 12) * 0.2 * pl.bump))
		end
	end
end)

-- ===== 強化屋（広場：近づくと強化メニュー）=====
local SHOP_C = Vector3.new(-42, 0, -2)
do
	local wood = Color3.fromRGB(196, 150, 100)
	local base = lpart(Vector3.new(5, 4, 12), CFrame.new(SHOP_C + Vector3.new(0, 2, 0)), wood)
	base.CanCollide = true
	lpart(Vector3.new(5.4, 0.4, 12.4), CFrame.new(SHOP_C + Vector3.new(0, 4.2, 0)), Color3.fromRGB(230, 200, 160))
	for _, z in { -5.6, 5.6 } do
		lpart(Vector3.new(0.6, 10, 0.6), CFrame.new(SHOP_C + Vector3.new(-2.2, 5, z)), wood)
		lpart(Vector3.new(0.6, 10, 0.6), CFrame.new(SHOP_C + Vector3.new(2.2, 5, z)), wood)
	end
	lpart(Vector3.new(7, 0.6, 13.6), CFrame.new(SHOP_C + Vector3.new(0, 10.2, 0)) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(60, 150, 70))
	-- 店の前の丸（ここに立つ）
	local mat = lpart(Vector3.new(0.2, 8, 8), CFrame.new(SHOP_C + Vector3.new(6.5, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 210, 40), Enum.PartType.Cylinder)
	mat.Material = Enum.Material.Neon
	mat.Transparency = 0.4
	-- 腕・わさび・皿のかざり
	lpart(Vector3.new(1.4, 0.8, 1.4), CFrame.new(SHOP_C + Vector3.new(1, 4.8, -3)), Color3.fromRGB(110, 200, 70), Enum.PartType.Ball)
	lpart(Vector3.new(0.15, 1.8, 1.8), CFrame.new(SHOP_C + Vector3.new(1, 4.5, 3)) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
end
local shopSign = Instance.new("BillboardGui")
shopSign.Size = UDim2.fromOffset(200, 60)
shopSign.StudsOffsetWorldSpace = SHOP_C + Vector3.new(0, 13, 0)
shopSign.LightInfluence = 0
shopSign.MaxDistance = 150
shopSign.Parent = laneF
local ssT = txt(shopSign, UDim2.fromScale(1, 1), UDim2.new(), 30, YEL)
ssT.TextStrokeTransparency = 0
ssT.Text = "強化屋"
RunService.Heartbeat:Connect(function()
	local ch = me.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near = false
	if hrp and mode == "idle" then
		local d = (hrp.Position - (SHOP_C + Vector3.new(6.5, 0, 0))) * Vector3.new(1, 0, 1)
		near = d.Magnitude < 6
	end
	upF.Visible = near
end)

-- ===== ネタ帳 =====
local bookB = btn(ui, "ネタ帳", UDim2.fromOffset(130, 46), UDim2.fromOffset(16, 180), Color3.fromRGB(230, 120, 60))
local bookF = Instance.new("Frame")
bookF.BackgroundColor3 = NAVY
bookF.Size = UDim2.fromOffset(560, 360)
bookF.AnchorPoint = Vector2.new(0.5, 0.5)
bookF.Position = UDim2.fromScale(0.5, 0.5)
bookF.Visible = false
bookF.ZIndex = 10
bookF.Parent = ui
round(bookF, 18)
stroke(bookF, 4)
local bookT = txt(bookF, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 6), 26, YEL)
bookT.Text = "ネタ帳"
bookT.ZIndex = 11
local bookX = btn(bookF, "とじる", UDim2.fromOffset(100, 38), UDim2.new(1, -10, 0, 8), RED, Vector2.new(1, 0))
bookX.ZIndex = 11
local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Size = UDim2.new(1, -24, 1, -64)
grid.Position = UDim2.fromOffset(12, 54)
grid.ZIndex = 11
grid.Parent = bookF
local gl = Instance.new("UIGridLayout")
gl.CellSize = UDim2.fromOffset(126, 92)
gl.CellPadding = UDim2.fromOffset(8, 8)
gl.SortOrder = Enum.SortOrder.LayoutOrder
gl.Parent = grid
local function drawBook()
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local inv = (prof and prof.inv) or {}
	for i, nt in Cfg.NETA do
		local cnt = inv[nt.id] or 0
		local c = Instance.new("Frame")
		c.BackgroundColor3 = Color3.fromRGB(255, 246, 225)
		c.LayoutOrder = i
		c.ZIndex = 12
		c.Parent = grid
		round(c, 12)
		-- 顔つきの 3D 寿司
		local vp = Instance.new("ViewportFrame")
		vp.BackgroundTransparency = 1
		vp.Size = UDim2.fromOffset(60, 60)
		vp.Position = UDim2.fromOffset(2, 2)
		vp.ZIndex = 13
		vp.Parent = c
		local sm = makeSushi(true, nt.id)
		for _, d in sm:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = 0
			elseif d:IsA("SurfaceGui") then
				d:Destroy()
			end
		end
		placeSushi(sm, 0, 0, 0)
		sm:PivotTo(CFrame.Angles(0, math.rad(-18), 0))
		sm.Parent = vp
		local vc = Instance.new("Camera")
		vc.FieldOfView = 40
		vc.CFrame = CFrame.lookAt(Vector3.new(0, 1.3, 5.6), Vector3.new(0, 0.2, 0))
		vc.Parent = vp
		vp.CurrentCamera = vc
		local im = vp
		local nm = txt(c, UDim2.new(1, -62, 0, 22), UDim2.fromOffset(60, 6), 15, Color3.fromRGB(80, 45, 20))
		nm.TextStrokeTransparency = 1
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextScaled = true
		nm.ZIndex = 13
		local ct = txt(c, UDim2.new(1, -62, 0, 26), UDim2.fromOffset(60, 30), 20, Color3.fromRGB(220, 130, 20))
		ct.TextStrokeTransparency = 1
		ct.TextXAlignment = Enum.TextXAlignment.Left
		ct.ZIndex = 13
		local ic = txt(c, UDim2.new(1, -8, 0, 22), UDim2.fromOffset(6, 64), 14, Color3.fromRGB(40, 150, 60))
		ic.TextStrokeTransparency = 1
		ic.TextXAlignment = Enum.TextXAlignment.Left
		ic.ZIndex = 13
		ic.Text = "レーンで +" .. nt.inc .. " / 秒"
		if cnt > 0 then
			-- 顔（ViewportFrame には顔の絵が出ないので上に重ねる）
			local fc = img(vp, "face1", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.5, 0.6), Vector2.new(0.5, 0.5))
			fc.ZIndex = 14
			regFace(fc, { fc })
			nm.Text = nt.n
			ct.Text = "× " .. cnt
		else
			-- まだ持っていないネタはかげだけ
			im.ImageColor3 = Color3.new(0, 0, 0)
			im.ImageTransparency = 0.4
			nm.Text = "？？？"
			ct.Text = ""
		end
	end
end
bookB.Activated:Connect(function()
	bookF.Visible = not bookF.Visible
	if bookF.Visible then
		drawBook()
	end
end)
bookX.Activated:Connect(function()
	bookF.Visible = false
end)

ev.OnClientEvent:Connect(function(m: any)
	if type(m) ~= "table" then
		return
	end
	if m.t == "data" then
		prof = m.p
		incN = m.inc or incN
		draw()
	elseif m.t == "c" then
		if prof then
			prof.coins = m.c
			incN = m.inc or incN
			draw()
		end
	elseif m.t == "res" then
		showRes(m)
	elseif m.t == "other" then
		replay(m)
	end
end)

setIdle()
