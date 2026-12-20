--!strict
-- 一人称の操作：視点固定、ステッキの見た目（ビューモデル）、発射、リロード、弱いエイムアシスト。
-- 弾数はクライアントで先読みして表示し、サーバーの AmmoChanged で正しい値に合わせる。
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local Wands = require(Shared:WaitForChild("Wands"))

local player = Players.LocalPlayer
local C = GameConfig.Combat

local FPS = {}
FPS.__index = FPS

-- ctx: { net, fx, ui, state }
function FPS.new(ctx: any)
	local self = setmetatable({}, FPS)
	self.net = ctx.net
	self.fx = ctx.fx
	self.ctx = ctx
	self.active = false
	self.alive = false
	self.firing = false
	self.weapon = nil :: any
	self.ammo = 0
	self.mag = 0
	self.reloadEnd = 0
	self.lastShot = 0
	self.seq = 0
	self.recoil = 0
	self.vm = nil :: Model?
	self.vmOffset = CFrame.new(0.95, -0.95, -1.9) * CFrame.Angles(math.rad(-68), math.rad(8), math.rad(-6))
	self.bob = 0
	self:_bindInput()
	RunService:BindToRenderStep("MagicFPS", Enum.RenderPriority.Camera.Value + 1, function(dt)
		self:_step(dt)
	end)
	return self
end

function FPS:_bindInput()
	UserInputService.InputBegan:Connect(function(input, gp)
		if not self.active then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 and not gp then
			self.firing = true
		elseif input.KeyCode == Enum.KeyCode.R and not gp then
			self:reload()
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			self.firing = true
		elseif input.KeyCode == Enum.KeyCode.ButtonX then
			self:reload()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			self.firing = false
		end
	end)
end

function FPS:setFiring(on: boolean)
	self.firing = on and self.active
end

function FPS:setSensitivity(s: number)
	UserInputService.MouseDeltaSensitivity = 0.4 + s * 1.6
end

-- ビューモデル差し替え API（武器を替えるとき・試合開始時）
function FPS:setViewModel(weaponId: string)
	if self.vm then
		self.vm:Destroy()
		self.vm = nil
	end
	local folder = ReplicatedStorage:FindFirstChild(Wands.FOLDER)
	local tpl = folder and folder:FindFirstChild(weaponId)
	if not tpl then
		return
	end
	local m = (tpl :: Model):Clone()
	m.Name = "ViewModel"
	m:ScaleTo(0.42)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CastShadow = false
		end
	end
	local h = Instance.new("Highlight")
	h.FillTransparency = 1
	h.OutlineColor = Wands.OutlineColor
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
	m.Parent = workspace.CurrentCamera
	self.vm = m
end

function FPS:enter(weaponId: string)
	local w = WeaponConfig.get(weaponId) or WeaponConfig.get(GameConfig.StarterWeaponId)
	self.weapon = w
	self.mag = w.MagSize
	self.ammo = w.MagSize
	self.reloadEnd = 0
	self.active = true
	self.alive = true
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	UserInputService.MouseIconEnabled = false
	self:setViewModel(w.WeaponId)
	self.ctx.ui:setAmmo(self.ammo, self.mag, 0)
end

function FPS:exit()
	self.active = false
	self.firing = false
	if self.vm then
		self.vm:Destroy()
		self.vm = nil
	end
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 0.5
	UserInputService.MouseIconEnabled = true
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	-- 一人称から戻す
	task.defer(function()
		player.CameraMinZoomDistance = 6
		task.wait()
		player.CameraMinZoomDistance = 0.5
	end)
	self.fx:clearEnemies()
end

function FPS:setAlive(on: boolean)
	self.alive = on
	if self.vm then
		for _, p in self.vm:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = on and 0 or 1
			end
		end
	end
	if not on then
		self.firing = false
	end
end

function FPS:serverAmmo(info: any)
	if typeof(info) ~= "table" then
		return
	end
	self.ammo = info.ammo or self.ammo
	self.mag = info.mag or self.mag
	if info.reload then
		self.reloadEnd = os.clock() + info.reload
	else
		self.reloadEnd = 0
	end
	self.ctx.ui:setAmmo(self.ammo, self.mag, info.reload or 0)
end

function FPS:reload()
	if not self.active or not self.weapon then
		return
	end
	if self.reloadEnd > os.clock() or self.ammo >= self.mag then
		return
	end
	self.reloadEnd = os.clock() + self.weapon.ReloadTime
	self.net:send("Reload")
	self.fx:play("reload")
	self.ctx.ui:setAmmo(self.ammo, self.mag, self.weapon.ReloadTime)
end

-- 相手の一覧（同じ試合の人）
function FPS:enemies(): { Player }
	local out = {}
	local sb = self.ctx.state.scoreboard or {}
	for _, row in sb do
		if row.UserId ~= player.UserId then
			local p = Players:GetPlayerByUserId(row.UserId)
			if p then
				table.insert(out, p)
			end
		end
	end
	return out
end

-- 弱いエイムアシスト：画面中心の近く（数度以内）の相手の方へ、ほんの少しだけ向きを寄せる
function FPS:_assist(origin: Vector3, dir: Vector3): Vector3
	local settings = self.ctx.state.profile and self.ctx.state.profile.Settings
	if settings and settings.AimAssist == false then
		return dir
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local strength = touch and C.AimAssistTouch or C.AimAssistMouse
	local best, bestAng = nil, math.rad(C.AimAssistAngle)
	for _, p in self:enemies() do
		local char = p.Character
		local t = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")) :: BasePart?
		if t then
			local to = t.Position - origin
			if to.Magnitude < (self.weapon and self.weapon.Range or 200) then
				local ang = math.acos(math.clamp(dir:Dot(to.Unit), -1, 1))
				if ang < bestAng then
					best, bestAng = to.Unit, ang
				end
			end
		end
	end
	if best then
		return dir:Lerp(best, strength).Unit
	end
	return dir
end

function FPS:_tryFire()
	local w = self.weapon
	if not w or not self.alive then
		return
	end
	local now = os.clock()
	if self.reloadEnd > 0 then
		if now < self.reloadEnd then
			return
		end
		self.reloadEnd = 0
		self.ammo = self.mag
	end
	if now - self.lastShot < 1 / w.FireRate then
		return
	end
	if self.ammo <= 0 then
		self:reload()
		return
	end
	self.lastShot = now
	self.ammo -= 1
	self.seq += 1
	local cam = workspace.CurrentCamera
	local origin = cam.CFrame.Position
	local dir = self:_assist(origin, cam.CFrame.LookVector)
	self.net:send("Fire", origin, dir, self.seq)
	-- 見た目の弾道（手元から）
	local muzzle = origin + cam.CFrame.RightVector * 0.6 - cam.CFrame.UpVector * 0.4 + cam.CFrame.LookVector * 1.5
	if self.vm and self.vm.PrimaryPart then
		local _, size = self.vm:GetBoundingBox()
		muzzle = (self.vm:GetPivot() * CFrame.new(0, size.Y * 0.75, 0)).Position
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, cam, self.fx.folder }
	for _ = 1, w.Pellets do
		local d = dir
		if w.Spread > 0 then
			local cf = CFrame.lookAt(Vector3.zero, dir)
			local a = math.random() * math.pi * 2
			local r = math.rad(w.Spread) * math.sqrt(math.random())
			d = (cf * CFrame.Angles(0, 0, a) * CFrame.Angles(r, 0, 0)).LookVector
		end
		local res = workspace:Raycast(origin, d * w.Range, params)
		local hit = res and res.Position or origin + d * w.Range
		self.fx:shot(w.WeaponId, muzzle, hit)
		if res then
			self.fx:burst(hit, w.Colors, false)
		end
	end
	self.fx:play("shot", 0.9 + math.random() * 0.2)
	self.recoil = math.min(self.recoil + 0.6, 1.4)
	self.ctx.ui:setAmmo(self.ammo, self.mag, 0)
	if self.ammo <= 0 then
		self:reload()
	end
end

function FPS:_step(dt: number)
	if not self.active then
		return
	end
	if self.firing then
		self:_tryFire()
	end
	if self.reloadEnd > 0 and os.clock() >= self.reloadEnd then
		self.reloadEnd = 0
		self.ammo = self.mag
		self.ctx.ui:setAmmo(self.ammo, self.mag, 0)
	end
	-- ビューモデル：ゆれ＋反動＋リロードでくるっと回る
	local cam = workspace.CurrentCamera
	if self.vm then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local speed = hum and hum.MoveDirection.Magnitude or 0
		self.bob += dt * (speed > 0.1 and 9 or 2)
		local amp = speed > 0.1 and 0.06 or 0.015
		local bobCf = CFrame.new(math.sin(self.bob) * amp, math.abs(math.cos(self.bob)) * amp, 0)
		self.recoil = math.max(0, self.recoil - dt * 7)
		local rec = CFrame.new(0, 0, self.recoil * 0.25) * CFrame.Angles(math.rad(self.recoil * 10), 0, 0)
		local spin = CFrame.identity
		if self.reloadEnd > 0 and self.weapon then
			local t = 1 - math.clamp((self.reloadEnd - os.clock()) / self.weapon.ReloadTime, 0, 1)
			spin = CFrame.new(0, -0.4 * math.sin(t * math.pi), 0) * CFrame.Angles(0, t * math.pi * 2, 0)
		end
		self.vm:PivotTo(cam.CFrame * self.vmOffset * bobCf * rec * spin)
	end
	-- 敵のふちどりを更新（数フレームごとで十分）
	self._hlT = (self._hlT or 0) + dt
	if self._hlT > 0.5 then
		self._hlT = 0
		self.fx:setEnemies(self:enemies())
	end
end

return FPS
