--!strict
-- ロビーの あそび（手元だけ）：トランポリンで ぴょーん、フォトスポットで しゃしん、バブルの ぱちん演出
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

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

-- しゃしん：UI を かくして カメラを 前に → 3・2・1 → パシャ！
function Lobby:photo()
	if self.busy then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	self.busy = true
	local ui = self.ctx.ui
	local cam = workspace.CurrentCamera
	local oldType = cam.CameraType
	local oldCf = cam.CFrame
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
	cam.CameraType = Enum.CameraType.Scriptable
	local look = root.CFrame.LookVector
	local target = root.Position + Vector3.new(0, 1.2, 0)
	local camPos = target + look * 11 + Vector3.new(0, 1.5, 0)
	TweenService:Create(cam, TweenInfo.new(0.6, Enum.EasingStyle.Sine), { CFrame = CFrame.lookAt(camPos, target) }):Play()
	ui:photoMode(true)
	for i = 3, 1, -1 do
		ui:photoCount(tostring(i))
		self.ctx.fx:play("countdown")
		task.wait(0.8)
	end
	ui:photoCount("")
	-- ここで 画面だけ（UI なし）
	ui:hideAll(true)
	task.wait(0.1)
	local captured: any = nil
	pcall(function()
		local CaptureService = game:GetService("CaptureService")
		CaptureService:CaptureScreenshot(function(contentId)
			captured = contentId
		end)
	end)
	task.wait(0.25)
	ui:hideAll(false)
	ui:photoFlash()
	self.ctx.fx:play("stamp")
	task.wait(0.6)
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
	cam.CameraType = oldType
	if oldType ~= Enum.CameraType.Scriptable then
		cam.CFrame = oldCf
	end
	self.busy = false
end

return Lobby
