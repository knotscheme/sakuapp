--!strict
-- じぶんの キャラの うごき（横だけ）と わざの 入力。
-- うごきは じぶんの 画面で、%・吹っとび・KO は サーバーが きめる。
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Pose = require(script.Parent:WaitForChild("Pose"))

local player = Players.LocalPlayer
local MV = GameConfig.Move

local FC = {}
FC.__index = FC

function FC.new(ctx: any)
	local self = setmetatable({}, FC)
	self.ctx = ctx
	self.center = Vector3.new(0, 60, 0)
	self.facing = 1
	self.busyUntil = 0
	self.stunUntil = 0
	self.invulnUntil = 0
	self.frozen = false
	self.airJumps = MV.MaxAirJumps
	self.lastJump = 0
	self.jumpHeld = false
	self.dropUntil = 0
	self.seq = 0
	self.buffer = nil :: { key: string, t: number }?
	self.lastKey = nil :: string?
	self.lastEnd = 0
	self.moveX = 0
	self.up = false
	self.down = false
	self.launched = false
	self.controls = nil :: any
	task.spawn(function()
		local ok, pm = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		end)
		if ok and pm then
			self.controls = pm:GetControls()
		end
	end)
	-- リセットボタンは つかえない（KO を かくす ずるを ふせぐ）
	task.spawn(function()
		for _ = 1, 20 do
			if pcall(function()
				StarterGui:SetCore("ResetButtonCallback", false)
			end) then
				break
			end
			task.wait(0.5)
		end
	end)
	self:_bindInput()
	RunService:BindToRenderStep("HA_Move", Enum.RenderPriority.Input.Value + 1, function(dt)
		self:_move(dt)
	end)
	RunService.Heartbeat:Connect(function(dt)
		self:_physics(dt)
	end)
	player.CharacterAdded:Connect(function(c)
		self:_onChar(c)
	end)
	if player.Character then
		self:_onChar(player.Character)
	end
	return self
end

function FC:_onChar(c: Model)
	local hum = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then
		return
	end
	hum.AutoRotate = false
	hum.UseJumpPower = true
	hum.JumpPower = MV.JumpPower
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			self.airJumps = JobConfig.airJumps(self.ctx.state and self.ctx.state.job, MV.MaxAirJumps)
			self.hoverLeft = 1.4
		end
	end)
	self.busyUntil = 0
	self.stunUntil = 0
	self.launched = false
end

function FC:parts(): (Model?, Humanoid?, BasePart?)
	local c = player.Character
	if not c then
		return nil, nil, nil
	end
	return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

----------------------------------------------------------------- 入力
function FC:_bindInput()
	local function act(key: string)
		return function(_, st: Enum.UserInputState)
			if st == Enum.UserInputState.Begin then
				self:press(key)
			elseif st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
				self:releasePress(key)
			end
			return Enum.ContextActionResult.Pass
		end
	end
	ContextActionService:BindAction("HA_Attack", act("attack"), false, Enum.KeyCode.J, Enum.KeyCode.ButtonX, Enum.UserInputType.MouseButton1)
	ContextActionService:BindAction("HA_Ult", act("ult"), false, Enum.KeyCode.L, Enum.KeyCode.Q, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonL1)
	ContextActionService:BindAction("HA_Special", act("special"), false, Enum.KeyCode.K, Enum.KeyCode.E, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonB, Enum.UserInputType.MouseButton2)
	UserInputService.JumpRequest:Connect(function()
		self:_jumpRequest()
	end)
	-- ジャンプボタンを はなしたか（おしっぱなしで 2段ジャンプが でないように）
	UserInputService.InputEnded:Connect(function(io)
		if io.KeyCode == Enum.KeyCode.Space or io.KeyCode == Enum.KeyCode.ButtonA or io.KeyCode == Enum.KeyCode.W or io.KeyCode == Enum.KeyCode.Up then
			self.jumpHeld = false
		end
	end)
	UserInputService.TouchEnded:Connect(function()
		self.jumpHeld = false
	end)
end

-- 上を おしているか（W/↑/スティック上）
function FC:_readIntent()
	local v = Vector3.zero
	if self.controls then
		local ok, mv = pcall(function()
			return self.controls:GetMoveVector()
		end)
		if ok and typeof(mv) == "Vector3" then
			v = mv
		end
	end
	local x = v.X
	-- はじき（フリック）：ほぼ まんなか から 一気に たおしたら スマッシュの 合図
	local now = os.clock()
	local ax = math.abs(x)
	if ax < 0.3 then
		self.lowT = now
	elseif ax >= 0.8 and (self.lastAx or 0) < 0.8 and now - (self.lowT or 0) < 0.1 then
		self.flickT = now
		self.flickDir = x > 0 and 1 or -1
	end
	self.lastAx = ax
	-- カメラが 横から なので、W/S（Z）は 上下として あつかう
	self.up = v.Z < -0.5
	self.down = v.Z > 0.5
	if math.abs(x) < 0.25 then
		x = 0
	end
	self.moveX = math.clamp(x, -1, 1)
end

-- UI の ボタンからも よばれる
function FC:press(kind: string)
	local key
	if kind == "ult" then
		if (self.ctx.state.meter or 0) < 100 then
			return
		end
		key = "ult"
	elseif kind == "attack" then
		if self.up then
			key = "up"
		elseif os.clock() - (self.flickT or 0) < 0.25 and self.flickDir then
			-- はじいて すぐ こうげき ＝ スマッシュ（あるいて こうげきは ふつうの れんぞく わざ）
			key = "side"
			self.flickT = 0
			if self.moveX == 0 or (self.moveX > 0 and 1 or -1) == self.flickDir then
				self.facing = self.flickDir
			end
		else
			key = "attack"
		end
	else
		key = self.up and "recover" or "special"
		if key == "special" and self:_canCharge() then
			-- ながおし まち：みじかく おせば ふつうの ひっさつ、ながく おせば タメ
			local token = {}
			self.holding = { t = os.clock(), token = token }
			task.delay(JobConfig.Charge.Hold, function()
				if self.holding and self.holding.token == token then
					self.holding = nil
					self:_chargeBegin()
				end
			end)
			return
		end
	end
	self:_tryAttack(key)
end

-- タメ攻撃が できる ときか（地上で、すきが なく、れんぞく わざの とちゅうでない）
function FC:_canCharge(): boolean
	if not JobConfig.move(self.ctx.state.job, "charge") then
		return false
	end
	local _, hum, root = self:parts()
	local now = os.clock()
	if not hum or not root or self.frozen or root.Anchored or self.charging then
		return false
	end
	if hum.FloorMaterial == Enum.Material.Air or now < self.busyUntil or now < self.stunUntil then
		return false
	end
	local C = JobConfig.Chain
	local nx = self.lastKey and C.Next[self.lastKey]
	if nx and C.Base[nx] == "special" and now <= (self.lastEnd or 0) + C.Window then
		return false
	end
	return true
end

-- ボタンを はなした
function FC:releasePress(kind: string)
	if kind ~= "special" then
		return
	end
	if self.charging then
		self:_chargeRelease()
	elseif self.holding then
		self.holding = nil
		self:_tryAttack("special")
	end
end

function FC:_chargeBegin()
	local _, hum, root = self:parts()
	local now = os.clock()
	if not hum or not root or self.frozen or now < self.stunUntil or now < self.busyUntil then
		return
	end
	local mv = JobConfig.move(self.ctx.state.job, "charge")
	if not mv then
		return
	end
	if self.moveX ~= 0 then
		self.facing = self.moveX > 0 and 1 or -1
	end
	local C = JobConfig.Charge
	local token = {}
	self.charging = { t0 = now, token = token }
	self.seq += 1
	self.busyUntil = now + C.Max + 0.5
	self.lastKey = nil
	self.buffer = nil
	self.ctx.net:send("Attack", "charge", self.facing, self.seq)
	pcall(function()
		Pose.play(player.Character, mv.Fx or "punch", C.Max, mv.Active, mv.Recovery)
		self.ctx.fx:chargeStart(player.Character, self.ctx.state.job)
	end)
	-- ながすぎたら じどうで はなす
	task.delay(C.Max, function()
		if self.charging and self.charging.token == token then
			self:_chargeRelease()
		end
	end)
end

function FC:_chargeRelease()
	local ch = self.charging
	if not ch then
		return
	end
	self.charging = nil
	local _, _, root = self:parts()
	local now = os.clock()
	local lvl = JobConfig.chargeLevel(now - ch.t0)
	local mv = JobConfig.chargeMove(self.ctx.state.job, lvl)
	if not mv or not root then
		self.busyUntil = now
		self.ctx.fx:chargeEnd(player.Character)
		return
	end
	if self.moveX ~= 0 then
		self.facing = self.moveX > 0 and 1 or -1
	end
	self.seq += 1
	self.ctx.net:send("Attack", "release", self.facing, self.seq)
	self.busyUntil = now + JobConfig.total(mv)
	self.lastKey = "charge"
	self.lastEnd = self.busyUntil
	self:_launchSelf(mv, root)
	local ok, err = pcall(function()
		Pose.play(player.Character, mv.Fx or "punch", mv.Startup, mv.Active, mv.Recovery)
		self.ctx.fx:swing(root.Position, self.ctx.state.job, "charge", self.facing, player.Character, lvl)
	end)
	if not ok then
		warn("[FX] " .. tostring(err))
	end
end

-- タメを とりけす（なぐられた・場面が かわった）
function FC:_chargeCancel()
	self.holding = nil
	if self.charging then
		self.charging = nil
		pcall(function()
			self.ctx.fx:chargeEnd(player.Character)
		end)
	end
end

function FC:_tryAttack(key: string)
	local now = os.clock()
	local _, hum, root = self:parts()
	if not hum or not root or self.frozen or root.Anchored then
		return
	end
	if now < self.busyUntil or now < self.stunUntil then
		self.buffer = { key = key, t = now }
		return
	end
	-- れんぞく わざ（1 → 2 → 3 だん）
	local C = JobConfig.Chain
	local nx = self.lastKey and C.Next[self.lastKey]
	if nx and C.Base[nx] == key and now <= (self.lastEnd or 0) + C.Window then
		key = nx
	end
	local mv = JobConfig.move(self.ctx.state.job, key)
	if not mv then
		return
	end
	self.lastKey = key
	-- ふりむき わざ
	if self.moveX ~= 0 then
		self.facing = self.moveX > 0 and 1 or -1
	end
	self.buffer = nil
	self.seq += 1
	self.busyUntil = now + JobConfig.total(mv)
	self.lastEnd = self.busyUntil
	-- 空中わざは その場で ピタッと 止まる（空中コンボ）。着地まで 合計 1.4 秒まで
	if not mv.SelfVel and hum.FloorMaterial == Enum.Material.Air and (self.hoverLeft or 1.4) > 0 then
		local d = math.min(mv.Startup + mv.Active + 0.1, self.hoverLeft or 1.4)
		self.hoverLeft = (self.hoverLeft or 1.4) - d
		self.hoverUntil = now + d
		self.hoverDamp = mv.Lunge and 1 or 0.85
	end
	-- サーバーへ さきに 送る（見た目で エラーが 出ても こうげきは とどく）
	self.ctx.net:send("Attack", key, self.facing, self.seq)
	if key == "ult" then
		-- 奥義：時間が 止まって オーラを ためてから はなつ
		local F = JobConfig.Ult.Freeze
		self.ctx.state.meter = 0
		self:timeStop(F)
		self.busyUntil = os.clock() + F + JobConfig.total(mv)
		self.lastEnd = self.busyUntil
		self.hoverUntil = 0
		pcall(function()
			self.ctx:ultFreeze(player.UserId, self.ctx.state.job, player.Character, F)
		end)
		task.delay(F, function()
			local _, _, r = self:parts()
			if r then
				self:_launchSelf(mv, r)
				self:_swingFx(key, mv, r)
			end
		end)
		return
	end
	self:_launchSelf(mv, root)
	self:_swingFx(key, mv, root)
end

function FC:_launchSelf(mv: any, root: BasePart)
	local v = root.AssemblyLinearVelocity
	if mv.Lunge then
		root.AssemblyLinearVelocity = Vector3.new(mv.Lunge * self.facing, math.max(v.Y, 0), 0)
	end
	if mv.SelfVel then
		root.AssemblyLinearVelocity = Vector3.new(mv.SelfVel.X * self.facing, mv.SelfVel.Y, 0)
		self.airJumps = 0
	end
end

function FC:_swingFx(key: string, mv: any, root: BasePart)
	local ok, err = pcall(function()
		Pose.play(player.Character, mv.Fx or "punch", mv.Startup, mv.Active, mv.Recovery)
		self.ctx.fx:swing(root.Position, self.ctx.state.job, key, self.facing, player.Character)
	end)
	if not ok then
		warn("[FX] " .. tostring(err))
	end
	if key == "ult" then
		self.ctx:onUlt(player.UserId, self.ctx.state.job, player.Character)
	end
end

-- 奥義の 時間停止：その場で 止まり、タイマーを ずらす
function FC:timeStop(dur: number)
	local _, hum, root = self:parts()
	local now = os.clock()
	self.busyUntil = math.max(self.busyUntil, now) + dur
	if self.charging then
		self.charging.t0 += dur
	end
	if self.stunUntil > now then
		self.stunUntil += dur
	end
	if self.invulnUntil > now then
		self.invulnUntil += dur
	end
	if (self.hoverUntil or 0) > now then
		self.hoverUntil += dur
	end
	self.buffer = nil
	if not root or root.Anchored then
		return
	end
	local v, w = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
	root.Anchored = true
	local token = {}
	self.stopToken = token
	self.stopLaunch = nil
	task.delay(dur, function()
		if self.stopToken ~= token or not root.Parent then
			return
		end
		root.Anchored = false
		-- 止まって いる あいだに 当たったら そちらを つかう
		local l = self.stopLaunch
		self.stopLaunch = nil
		if l then
			root.AssemblyLinearVelocity = l
		else
			root.AssemblyLinearVelocity = v
			root.AssemblyAngularVelocity = w
		end
		if hum and hum.Parent then
			hum:ChangeState(self.launched and Enum.HumanoidStateType.Physics or Enum.HumanoidStateType.Freefall)
		end
	end)
end

-- タッチの ジャンプボタン（Roblox の ボタンの かわり）
function FC:touchJump()
	local _, hum = self:parts()
	if not hum or self.frozen then
		return
	end
	-- hum.Jump は Roblox の そうさ部品が 毎フレーム 上書きするので、じぶんで とばす
	self.jumpHeld = false
	local _, _, root = self:parts()
	local now = os.clock()
	local st = hum:GetState()
	local air = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping or hum.FloorMaterial == Enum.Material.Air
	if not air and root and now >= self.stunUntil and now - self.lastJump > 0.18 then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, MV.JumpPower, 0)
	end
	self:_jumpRequest()
end

function FC:_jumpRequest()
	local now = os.clock()
	local _, hum, root = self:parts()
	if not hum or not root or self.frozen or now < self.stunUntil then
		return
	end
	if self.jumpHeld and now - self.lastJump < 0.35 then
		return
	end
	local st = hum:GetState()
	local air = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
	if air and now - self.lastJump > 0.18 and self.airJumps > 0 then
		self.airJumps -= 1
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, MV.DoubleJump, 0)
		self.ctx.fx:play("jump", 1.2, 0.6)
		pcall(Pose.flip, player.Character, 0.42, 1)
	elseif not air and now - self.lastJump > 0.18 then
		self.ctx.fx:play("jump", 1, 0.4)
	end
	self.lastJump = now
	self.jumpHeld = true
end

----------------------------------------------------------------- まいフレーム
function FC:_move(_dt: number)
	self:_readIntent()
	local _, hum, root = self:parts()
	if not hum or not root then
		return
	end
	local now = os.clock()
	if self.frozen or now < self.stunUntil or root.Anchored then
		hum:Move(Vector3.zero, false)
		hum.Jump = false
		return
	end
	local busy = now < self.busyUntil
	local onGround = hum.FloorMaterial ~= Enum.Material.Air
	hum.WalkSpeed = (busy and onGround) and MV.AttackWalkSpeed or (MV.WalkSpeed * ((JobConfig.get(self.ctx.state.job) or {}).Speed or 1))
	hum:Move(Vector3.new(self.moveX, 0, 0), false)
	if not busy and self.moveX ~= 0 then
		self.facing = self.moveX > 0 and 1 or -1
	end
	-- 上入力で ジャンプは しない（W は 上わざ用）
	-- バッファした わざ
	if self.buffer and not busy and now >= self.stunUntil then
		local b = self.buffer
		self.buffer = nil
		if now - b.t < 0.35 then
			self:_tryAttack(b.key)
		end
	end
end

function FC:_physics(dt: number)
	local _, hum, root = self:parts()
	if not hum or not root or root.Anchored then
		return
	end
	local now = os.clock()
	local p = root.Position
	local v = root.AssemblyLinearVelocity
	-- 吹っとび中
	if self.launched then
		local k = math.exp(-MV.HitstunDrag * dt)
		v = Vector3.new(v.X * k, v.Y, 0)
		if now >= self.stunUntil then
			self.launched = false
			if self.stopX then
				self.stopX = false
				v = Vector3.new(0, math.min(v.Y, 0), 0)
			end
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	elseif now < (self.hoverUntil or 0) and hum.FloorMaterial == Enum.Material.Air then
		-- 空中わざ中は ほぼ 止まる（ほんの少し 落ちる）
		v = Vector3.new(v.X * (self.hoverDamp or 0.85), math.min(v.Y * 0.5, -1), 0)
	elseif self.down and hum.FloorMaterial == Enum.Material.Air and v.Y < 10 and v.Y > -MV.FastFall then
		-- 早おち
		v = Vector3.new(v.X, -MV.FastFall, 0)
	end
	-- 平面に しばる
	if math.abs(p.Z - self.center.Z) > 0.05 or math.abs(v.Z) > 0.01 then
		v = Vector3.new(v.X, v.Y, 0)
		p = Vector3.new(p.X, p.Y, self.center.Z)
	end
	if v.Magnitude > MV.MaxSpeed then
		v = v.Unit * MV.MaxSpeed
	end
	root.AssemblyLinearVelocity = v
	if not self.launched then
		root.CFrame = CFrame.lookAt(p, p + Vector3.new(self.facing, 0, 0))
	elseif p.Z ~= root.Position.Z then
		root.CFrame = CFrame.new(p) * root.CFrame.Rotation
	end
	-- すりぬけ足場：下から 通れて、下を おすと おりられる
	local onSoft = false
	local feet = p.Y - GameConfig.Body.Low - 0.4
	if self.down and not self.launched and hum.FloorMaterial ~= Enum.Material.Air then
		for _, s in CollectionService:GetTagged("HA_Soft") do
			local top = s:GetAttribute("Top")
			if typeof(top) == "number" and math.abs(feet - top) < 1.2 and math.abs(p.X - (s :: BasePart).Position.X) < (s :: BasePart).Size.X / 2 + 1 then
				onSoft = true
			end
		end
		if onSoft then
			self.dropUntil = now + 0.35
		end
	end
	for _, s in CollectionService:GetTagged("HA_Soft") do
		local top = s:GetAttribute("Top")
		if typeof(top) == "number" and s:IsA("BasePart") then
			local solid = now >= self.dropUntil and feet >= top - 0.6 and v.Y <= 1
			if s.CanCollide ~= solid then
				s.CanCollide = solid
			end
		end
	end
	-- 無敵中は ちかちか
	local c = player.Character
	if c then
		local blink = now < self.invulnUntil and (math.floor(now * 12) % 2 == 0)
		local want = blink and 0.6 or 0
		if c:GetAttribute("HA_Blink") ~= want then
			c:SetAttribute("HA_Blink", want)
			for _, d in c:GetDescendants() do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and not d:GetAttribute("HA_Hidden") then
					d.LocalTransparencyModifier = want
				end
			end
		end
	end
end

----------------------------------------------------------------- サーバーから
function FC:onLaunch(info: any)
	local _, hum, root = self:parts()
	if not hum or not root then
		return
	end
	local now = os.clock()
	self.stunUntil = now + (info.stun or 0.2)
	self.busyUntil = 0
	self:_chargeCancel()
	self.buffer = nil
	self.lastKey = nil
	self.launched = true
	self.stopX = info.stopX == true
	self.hoverUntil = 0
	-- 吹っとばされたら 空中ジャンプが もどる
	self.airJumps = JobConfig.airJumps(self.ctx.state and self.ctx.state.job, MV.MaxAirJumps)
	hum.PlatformStand = true
	local vel: Vector3 = info.vel
	if root.Anchored and self.stopToken then
		self.stopLaunch = Vector3.new(vel.X, vel.Y, 0)
	end
	root.AssemblyLinearVelocity = Vector3.new(vel.X, vel.Y, 0)
	root.AssemblyAngularVelocity = Vector3.new(0, 0, (vel.X > 0 and -1 or 1) * math.min(20, vel.Magnitude / 6))
end

function FC:onRespawn(info: any)
	self.center = info.center or self.center
	self.invulnUntil = os.clock() + (info.invuln or 0)
	self:_chargeCancel()
	self.launched = false
	self.stunUntil = 0
	self.busyUntil = 0
	self.airJumps = JobConfig.airJumps(self.ctx.state and self.ctx.state.job, MV.MaxAirJumps)
	local _, hum, root = self:parts()
	if hum then
		hum.PlatformStand = false
	end
	if root and info.pos then
		local pos: Vector3 = info.pos
		self.facing = (pos.X - self.center.X) > 0 and -1 or 1
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(self.facing, 0, 0))
	end
end

function FC:setFrozen(on: boolean, maxSec: number?)
	self.frozen = on
	if on then
		self:_chargeCancel()
	end
	if on and maxSec then
		-- 「はじめ」の 合図が とどかなくても うごけるように
		local token = {}
		self.freezeToken = token
		task.delay(maxSec, function()
			if self.freezeToken == token then
				self.frozen = false
			end
		end)
	else
		self.freezeToken = nil
	end
end

function FC:setCenter(c: Vector3)
	self.center = c
end

return FC
