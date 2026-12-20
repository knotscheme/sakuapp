--!strict
-- ロビーの あそび（手元だけ）：トランポリンで ぴょーん、フォトスポットで しゃしん、バブルの ぱちん演出
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Img = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Img"))

local player = Players.LocalPlayer

local EMOTES = { 507770677, 507770239, 507771019 }

local Lobby = {}
Lobby.__index = Lobby

function Lobby.new(ctx: any)
	local self = setmetatable({}, Lobby)
	self.ctx = ctx
	self.lastBounce = 0
	self.nearPhoto = false
	self.busy = false
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	RunService.Heartbeat:Connect(function()
		self:_step(params)
	end)
	return self
end

function Lobby:_step(params: RaycastParams)
	if self.ctx.state.match then
		if self.nearPhoto then
			self.nearPhoto = false
			self.ctx.ui:setPhotoButton(false)
		end
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	-- トランポリン
	local tramps = CollectionService:GetTagged("PP_Trampoline")
	if #tramps > 0 then
		params.FilterDescendantsInstances = tramps
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -4, 0), params)
		local now = os.clock()
		if hit and now - self.lastBounce > 0.35 and root.AssemblyLinearVelocity.Y <= 2 then
			self.lastBounce = now
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, 82, v.Z)
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
			self.ctx.fx:play("pop", 1.2)
			self.ctx.fx:burst(hit.Position, { Color3.fromRGB(255, 170, 210), Color3.fromRGB(255, 240, 160) }, false)
		end
	end
	-- フォトスポット
	local near = false
	for _, s in CollectionService:GetTagged("PP_PhotoSpot") do
		if s:IsA("BasePart") and (s.Position - root.Position).Magnitude < 6 then
			near = true
		end
	end
	if near ~= self.nearPhoto then
		self.nearPhoto = near
		self.ctx.ui:setPhotoButton(near)
	end
end

-- バブルが われた（だれかが さわった）
function Lobby:bubble(pos: Vector3, byMe: boolean)
	self.ctx.fx:burst(pos, { Color3.fromRGB(170, 220, 255), Color3.fromRGB(255, 200, 235), Color3.new(1, 1, 1) }, false)
	if byMe then
		self.ctx.fx:play("pop", 1.4)
		self.ctx.ui:floatText("ぱちん！", Color3.fromRGB(120, 180, 255))
	end
end

-- しゃしんの かざり わく（カメラに うつる）
local function makeFrame(): ScreenGui
	local sg = Instance.new("ScreenGui")
	sg.Name = "PhotoDeco"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 50
	sg.ResetOnSpawn = false
	local function edge(size: UDim2, pos: UDim2)
		local f = Instance.new("Frame")
		f.Size = size
		f.Position = pos
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromRGB(255, 250, 253)
		f.Parent = sg
		return f
	end
	edge(UDim2.new(1, 0, 0, 18), UDim2.new())
	edge(UDim2.new(0, 18, 1, 0), UDim2.new())
	edge(UDim2.new(0, 18, 1, 0), UDim2.new(1, -18, 0, 0))
	local bottom = edge(UDim2.new(1, 0, 0, 64), UDim2.new(0, 0, 1, -64))
	local inner = Instance.new("Frame")
	inner.Size = UDim2.new(1, -36, 1, -82)
	inner.Position = UDim2.fromOffset(18, 18)
	inner.BackgroundTransparency = 1
	inner.Parent = sg
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(255, 170, 210)
	st.Parent = inner
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 18)
	cr.Parent = inner
	-- したの 文字
	local logo = Instance.new("ImageLabel")
	logo.Size = UDim2.fromOffset(170, 56)
	logo.Position = UDim2.new(0, 22, 0.5, -28)
	logo.BackgroundTransparency = 1
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Image = Img.Logo
	logo.Parent = bottom
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(0.5, 0, 0, 40)
	t.AnchorPoint = Vector2.new(1, 0.5)
	t.Position = UDim2.new(1, -24, 0.5, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Right
	t.TextColor3 = Color3.fromRGB(230, 100, 160)
	t.Text = ("♡ %s ・ %s"):format(player.DisplayName, os.date("%Y.%m.%d"))
	t.Parent = bottom
	-- すみっこの スタンプ
	local corners = {
		{ UDim2.fromOffset(6, 6), -14 },
		{ UDim2.new(1, -96, 0, 6), 12 },
	}
	for i, c in corners do
		local im = Instance.new("ImageLabel")
		im.Size = UDim2.fromOffset(90, 90)
		im.Position = c[1]
		im.Rotation = c[2]
		im.BackgroundTransparency = 1
		im.Image = Img.Stamps[(i == 1 and 1 or 3)] or ""
		im.Parent = sg
	end
	return sg
end

-- いちばん近い フォトスポット
local function nearestSpot(pos: Vector3): BasePart?
	local best, bd = nil, math.huge
	for _, s in CollectionService:GetTagged("PP_PhotoSpot") do
		if s:IsA("BasePart") then
			local d = (s.Position - pos).Magnitude
			if d < bd then
				best, bd = s, d
			end
		end
	end
	return best
end

-- しゃしん：かわいい 背景を まっすぐ 正面から → 3・2・1 → パシャ！
function Lobby:photo()
	if self.busy then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum then
		return
	end
	local spot = nearestSpot(root.Position)
	if not spot then
		return
	end
	self.busy = true
	local ui = self.ctx.ui
	local cam = workspace.CurrentCamera
	local oldType = cam.CameraType
	local oldCf = cam.CFrame
	local oldFov = cam.FieldOfView
	local oldWalk, oldJump, oldJumpH, oldRot = hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate
	-- スポットの まんなかで カメラの ほうを むく
	local front = spot.CFrame.LookVector
	local stand = spot.Position + Vector3.new(0, root.Position.Y - spot.Position.Y, 0)
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(stand, stand + front)
	-- ポーズ
	local animator = hum:FindFirstChildOfClass("Animator")
	local track: AnimationTrack? = nil
	if animator then
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. EMOTES[math.random(#EMOTES)]
		local ok, t = pcall(function()
			return animator:LoadAnimation(a)
		end)
		if ok and t then
			track = t
			t.Priority = Enum.AnimationPriority.Action
			t.Looped = true
			t:Play()
		end
	end
	-- 大きい アバターでも 入るように きょりを きめる
	local h = 5
	pcall(function()
		h = math.clamp(char:GetExtentsSize().Y, 4, 14)
	end)
	local dist = math.max(13, h * 2.3)
	local target = stand + Vector3.new(0, h * 0.35, 0)
	local camPos = stand + front * dist + Vector3.new(0, h * 0.45 + 0.8, 0)
	cam.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(cam, TweenInfo.new(0.7, Enum.EasingStyle.Sine), { CFrame = CFrame.lookAt(camPos, target), FieldOfView = 46 }):Play()
	-- ばえる 色（白とびしないように 少し こく・くっきり）
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "PhotoCC"
	cc.Brightness = -0.03
	cc.Contrast = 0.14
	cc.Saturation = 0.3
	cc.TintColor = Color3.fromRGB(255, 248, 252)
	cc.Parent = Lighting
	-- もとからある ぼかし・ひかりすぎ を いったん よわく
	local restore = {}
	for _, e in Lighting:GetChildren() do
		if e:IsA("BloomEffect") then
			restore[e] = e.Intensity
			e.Intensity = math.min(e.Intensity, 0.15)
		elseif e:IsA("Atmosphere") then
			restore[e] = e.Haze
			e.Haze = 0
		end
	end
	local face = Instance.new("PointLight")
	face.Color = Color3.fromRGB(255, 236, 246)
	face.Brightness = 0.5
	face.Range = 10
	face.Parent = root
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Rate = 8
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Speed = NumberRange.new(1, 2.5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 220, 245), Color3.fromRGB(255, 230, 150))
	sparkle.LightEmission = 0.8
	sparkle.Parent = root

	ui:photoMode(true)
	for i = 3, 1, -1 do
		ui:photoCount(tostring(i))
		self.ctx.fx:play("countdown")
		task.wait(0.8)
	end
	ui:photoCount("")
	-- ここで UI を かくして かざり わくだけ のこす
	ui:hideAll(true)
	local deco = makeFrame()
	deco.Parent = player:WaitForChild("PlayerGui")
	task.wait(0.15)
	local captured: any = nil
	pcall(function()
		local CaptureService = game:GetService("CaptureService")
		CaptureService:CaptureScreenshot(function(contentId)
			captured = contentId
		end)
	end)
	task.wait(0.3)
	deco:Destroy()
	ui:hideAll(false)
	ui:photoFlash()
	self.ctx.fx:play("shutter")
	task.wait(0.5)
	if captured then
		pcall(function()
			game:GetService("CaptureService"):PromptSaveCapturesToGallery({ captured }, function() end)
		end)
	end
	task.wait(0.8)
	ui:photoMode(false)
	if track then
		track:Stop(0.3)
	end
	for _, o in { cc, face, sparkle } do
		o:Destroy()
	end
	for e, v in restore do
		if e:IsA("BloomEffect") then
			e.Intensity = v
		else
			(e :: Atmosphere).Haze = v
		end
	end
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate = oldWalk, oldJump, oldJumpH, oldRot
	cam.FieldOfView = oldFov
	cam.CameraType = oldType
	if oldType ~= Enum.CameraType.Scriptable then
		cam.CFrame = oldCf
	end
	self.busy = false
end

return Lobby
