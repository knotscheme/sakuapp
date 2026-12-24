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
local GiantConfig = require(Shared:WaitForChild("Config"):WaitForChild("GiantConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local ItemConfig = require(Shared:WaitForChild("Config"):WaitForChild("ItemConfig"))
local PetConfig = require(Shared:WaitForChild("Config"):WaitForChild("PetConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Pose = require(script.Parent:WaitForChild("Pose"))

local player = Players.LocalPlayer
local MV = GameConfig.Move
local GUARD = GameConfig.Guard

local FLICK_Z = 0.18 -- 上下を はじいてから この秒までに 攻撃すると スマッシュ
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
	self.recoverUsed = false -- 上＋必殺は 着地まで 1回だけ
	self.recoverT = 0
	self.blastTop = StageConfig.Lobby.Blast.Top
	self.stamina = MV.Dash.Max
	self.exhausted = false
	self.dashing = nil :: number?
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
	self.guarding = false
	self.gp = GUARD.Max
	self.downT0 = 0
	self.dropReq = 0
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
		-- おなじ むきに 2回 はじいたら ダッシュ
		if self.prevFlickDir == self.flickDir and now - (self.prevFlickT or 0) < MV.Dash.Window then
			self.dashReq = self.flickDir
			self.prevFlickT = 0
		else
			self.prevFlickT = now
			self.prevFlickDir = self.flickDir
		end
	end
	self.lastAx = ax
	-- カメラが 横から なので、W/S（Z）は 上下として あつかう
	self.up = v.Z < -0.5
	local down = v.Z > 0.5
	-- 上下の はじき：まんなか から 一気に たおして すぐ こうげき ＝ 上・下スマッシュ
	local az = math.abs(v.Z)
	if az < 0.3 then
		self.lowTZ = now
	elseif az >= 0.75 and (self.lastAz or 0) < 0.75 and now - (self.lowTZ or 0) < 0.1 and ax < 0.6 then
		self.flickTZ = now
	end
	self.lastAz = az
	if down and not self.down then
		self.downT0 = now
	elseif not down and self.down and now - self.downT0 < GUARD.Hold then
		-- みじかく おした ＝ 足場を おりる
		self.dropReq = now
	end
	self.down = down
	-- ほぼ 真下（ななめ下で あるいている ときは ガードしない）
	self.downStraight = down and math.abs(v.X) < 0.45
	if math.abs(x) < 0.25 then
		x = 0
	end
	self.moveX = math.clamp(x, -1, 1)
end

-- UI の ボタンからも よばれる
function FC:press(kind: string)
	local key
	-- ガード中に おしたら ガードを といて すぐ わざ
	if self.guarding then
		self:guardOff()
	end
	if kind == "ult" then
		if (self.ctx.state.meter or 0) < 100 then
			return
		end
		key = "ult"
	elseif kind == "attack" then
		local _, hum0 = self:parts()
		local inAir = hum0 ~= nil and hum0.FloorMaterial == Enum.Material.Air
		if self.down and inAir then
			-- 空中で 下＋攻撃 ＝ 下げり
			key = "down"
		elseif (self.up or self.down) and not inAir then
			-- はじいて すぐ ＝ スマッシュ、おしながら ＝ 上攻撃／しゃがんで 下段
			local flick = os.clock() - (self.flickTZ or 0) < FLICK_Z
			key = self.up and (flick and "upSm" or "up") or (flick and "downSm" or "low")
			self.flickTZ = 0
			if self.down then
				self.downT0 = 0 -- わざを 出した ときは 足場を おりない
			end
		elseif self.up then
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
		local _, humS = self:parts()
		if self.down and humS and humS.FloorMaterial == Enum.Material.Air then
			-- 空中で 下＋必殺 ＝ メテオダイブ
			self:_tryAttack("downSp")
			return
		elseif self.down and humS then
			-- 地上で 下＋必殺 ＝ しゃがんで 大きな 足ばらい
			self.downT0 = 0
			self:_tryAttack("low2")
			return
		end
		key = self.up and "recover" or "special"
		if key == "special" and self:_canCharge() then
			-- ながおし まち：みじかく おせば ふつうの ひっさつ、ながく おせば タメ
			local token = {}
			self.holding = { t = os.clock(), token = token }
			-- れんぞく わざの 何だんめでも OK。すきが ある あいだは おしっぱなしで まち、うごけたら すぐ タメる
			task.delay(JobConfig.Charge.Hold, function()
				while self.holding and self.holding.token == token do
					if self:_chargeReady() then
						self.holding = nil
						self:_chargeBegin()
						return
					end
					task.wait(0.03)
				end
			end)
			return
		end
	end
	self:_tryAttack(key)
end

-- タメ攻撃を まてるか（タメの ある キャラなら、れんぞく わざの 1・2・3 だんめ どこでも 長おしで まつ）
function FC:_canCharge(): boolean
	if not JobConfig.move(self.ctx.state.job, "charge") then
		return false
	end
	local _, hum, root = self:parts()
	if not hum or not root or self.frozen or root.Anchored or self.charging then
		return false
	end
	return true
end

-- いま タメを はじめられるか（地上で、すきも ひるみも ない）
function FC:_chargeReady(): boolean
	local _, hum, root = self:parts()
	local now = os.clock()
	if not hum or not root or self.frozen or root.Anchored or self.charging then
		return false
	end
	return hum.FloorMaterial ~= Enum.Material.Air and now >= self.busyUntil and now >= self.stunUntil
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
	local mv = JobConfig.live(JobConfig.chargeMove(self.ctx.state.job, lvl), player.Character)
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
	if self.ctx.riding and self.ctx.riding() then
		self.ctx:setRide(false) -- こうげきする ときは おりる
	end
	local now = os.clock()
	local _, hum, root = self:parts()
	if not hum or not root or self.frozen or root.Anchored then
		return
	end
	if now < self.busyUntil or now < self.stunUntil then
		self.buffer = { key = key, t = now }
		return
	end
	-- 上＋必殺（復帰）は 着地するまで 1回だけ（れんだで 空の 場外まで のぼらない ように）
	if key == "recover" and self.recoverUsed then
		return
	end
	-- れんぞく わざ（1 → 2 → 3 だん）
	local C = JobConfig.Chain
	local nx = self.lastKey and C.Next[self.lastKey]
	if nx and C.Base[nx] == key and now <= (self.lastEnd or 0) + C.Window then
		key = nx
	end
	local mv = JobConfig.live(JobConfig.move(self.ctx.state.job, key), player.Character)
	if not mv then
		return
	end
	if key == "recover" then
		self.recoverUsed = true
		self.recoverT = now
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
	if mv.Dive then
		-- 一瞬 空中で ためて（Startup）から 真下へ
		self.hoverUntil = now + mv.Startup
		self.hoverDamp = 1
	elseif not mv.SelfVel and hum.FloorMaterial == Enum.Material.Air and (self.hoverLeft or 1.4) > 0 then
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
	self:_magnet(key, mv, root)
	self:_swingFx(key, mv, root)
end

-- 吸いつき：近くの 相手に むかって すっと よる（当たる 間合いで 止まる。すりぬけない）
local MAGNET_KEYS = { low = true, attack = true, attack2 = true, attack3 = true, side = true, special2 = true }
function FC:_target(range: number, root: BasePart): (BasePart?, number)
	local list = self.ctx.state.fighters or {}
	local myId = player.UserId
	local myTeam = nil
	for _, f in list do
		if f.id == myId then
			myTeam = f.team
		end
	end
	local best, bestD = nil, math.huge
	for _, f in list do
		if f.id ~= myId and not f.dead and not f.out and (myTeam == nil or f.team ~= myTeam) then
			local m = self.ctx.cam and self.ctx.cam:modelOf(f.id)
			local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				local d = r.Position - root.Position
				if math.abs(d.Y) < 5 and math.abs(d.X) < range and math.abs(d.X) < bestD then
					best, bestD = r, math.abs(d.X)
				end
			end
		end
	end
	-- スライム・ラッシュの スライムにも すいつく
	local sf = workspace:FindFirstChild("Slimes")
	if sf then
		for _, fo in sf:GetChildren() do
			for _, p in fo:GetChildren() do
				if p:IsA("BasePart") then
					local d = p.Position - root.Position
					if math.abs(d.Y) < 5 and math.abs(d.X) < range and math.abs(d.X) < bestD then
						best, bestD = p, math.abs(d.X)
					end
				end
			end
		end
	end
	return best, bestD
end

function FC:_magnet(key: string, mv: any, root: BasePart)
	if not MAGNET_KEYS[key] or mv.Proj or mv.SelfVel or mv.PullTo then
		return
	end
	local hit = mv.Hit or { X = 2.5, R = 2 }
	local r = self:_target(hit.X + hit.R + 5, root)
	if not r then
		return
	end
	local dx = r.Position.X - root.Position.X
	-- うしろに いても 近ければ ふりむく
	if dx * self.facing < 0 then
		if math.abs(dx) > 3.5 or self.moveX ~= 0 then
			return
		end
		self.facing = dx > 0 and 1 or -1
	end
	local stop = math.max(1.9, hit.X - 0.7)
	local gap = math.abs(dx) - stop
	local v = root.AssemblyLinearVelocity
	if gap > 0.2 then
		-- ふりかぶる あいだに とどく 速さ（はやすぎない）
		local sp = math.min(gap / math.max(0.07, mv.Startup + 0.03), 55)
		local vx = math.max(math.abs(v.X), sp)
		root.AssemblyLinearVelocity = Vector3.new(vx * self.facing, v.Y, 0)
		self.magnetStop = { x = r.Position.X - stop * self.facing, dir = self.facing, untilT = os.clock() + mv.Startup + mv.Active + 0.05 }
	elseif gap < -0.6 and not mv.Lunge then
		-- かさなって いたら その場で 止まる
		root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
	end
end

-- ヒットストップ：当たった しゅんかん 少しだけ 止まる（手ごたえ）
function FC:hitStop(dur: number, launchVel: Vector3?)
	local _, hum, root = self:parts()
	if not root or not hum then
		return
	end
	local now = os.clock()
	self.busyUntil = math.max(self.busyUntil, now) + dur
	self.lastEnd = math.max(self.lastEnd or 0, now) + dur
	if (self.hoverUntil or 0) > now then
		self.hoverUntil += dur
	end
	if self.stunUntil > now then
		self.stunUntil += dur
	end
	pcall(function()
		Pose.hold(player.Character, dur)
	end)
	if root.Anchored then
		if launchVel then
			self.stopLaunch = launchVel
		end
		return
	end
	local v = launchVel or root.AssemblyLinearVelocity
	local w = root.AssemblyAngularVelocity
	root.Anchored = true
	local token = {}
	self.stopToken = token
	self.stopLaunch = nil
	task.delay(dur, function()
		if self.stopToken ~= token or not root.Parent then
			return
		end
		root.Anchored = false
		local l = self.stopLaunch
		self.stopLaunch = nil
		root.AssemblyLinearVelocity = l or v
		root.AssemblyAngularVelocity = w
		if self.launched and self.tumble and hum.Parent then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		end
	end)
end

function FC:_launchSelf(mv: any, root: BasePart)
	local v = root.AssemblyLinearVelocity
	if mv.Lunge then
		root.AssemblyLinearVelocity = Vector3.new(mv.Lunge * self.facing, math.max(v.Y, 0), 0)
	end
	if mv.Rewind then
		self:_rewind(mv, root)
	elseif mv.SelfVel then
		root.AssemblyLinearVelocity = Vector3.new(mv.SelfVel.X * self.facing, mv.SelfVel.Y, 0)
		self.airJumps = 0
		self.selfRise = true
	end
	if mv.Dive then
		local d = { mv = mv, untilT = os.clock() + mv.Startup + mv.Active + 0.5, on = false }
		self.diving = d
		task.delay(mv.Startup, function()
			if self.diving == d and root.Parent and not self.launched then
				d.on = true
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3 + self.facing * (mv.DiveX or 4), -mv.Dive, 0)
			end
		end)
	end
end

-- クロノの 上＋強：Startup の あと、すこし まえに いた ところへ もどってから とびあがる
local REWIND = 1.1 -- なん秒 まえに もどるか
function FC:_rewind(mv: any, root: BasePart)
	local old = self.path and self.path[1]
	self.path = {}
	self.hoverUntil = os.clock() + mv.Startup
	self.hoverDamp = 1
	root.AssemblyLinearVelocity = Vector3.zero
	local seq = self.seq
	task.delay(mv.Startup, function()
		if self.seq ~= seq or self.launched or not root.Parent or root.Anchored then
			return
		end
		local cur = root.Position
		if old then
			local d = Vector3.new(old.p.X - cur.X, old.p.Y - cur.Y, 0)
			-- 下に もどって おちる ことは ない。ばしょが とおすぎる（出なおし など）ときも もどらない
			if d.Magnitude > 2 and d.Magnitude <= mv.Rewind and d.Y > -2 then
				pcall(function()
					self.ctx.fx:rewind(player.Character, d)
				end)
				root.CFrame += d
			end
		end
		root.AssemblyLinearVelocity = Vector3.new(mv.SelfVel.X * self.facing, mv.SelfVel.Y, 0)
		self.airJumps = 0
		self.selfRise = true
		self.hoverUntil = 0
	end)
end
function FC:_pathTick(now: number, root: BasePart)
	local job = JobConfig.get(self.ctx.state.job) :: any
	if not job or not job.Moves.recover.Rewind then
		self.path = nil
		return
	end
	local path = self.path or {}
	self.path = path
	table.insert(path, { t = now, p = root.Position })
	while #path > 1 and now - path[1].t > REWIND do
		table.remove(path, 1)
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
			hum:ChangeState((self.launched and self.tumble) and Enum.HumanoidStateType.Physics or Enum.HumanoidStateType.Freefall)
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
	if self.guarding then
		self:guardOff()
	end
	if self.jumpHeld and now - self.lastJump < 0.35 then
		return
	end
	local st = hum:GetState()
	local air = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
	if air and now - self.lastJump > 0.18 and self.airJumps > 0 then
		self.airJumps -= 1
		local v = root.AssemblyLinearVelocity
		local job = self.ctx.state.job
		root.AssemblyLinearVelocity = Vector3.new(v.X, JobConfig.airJumpVel(job, MV.DoubleJump), 0)
		self.selfRise = true
		local jc = JobConfig.get(job)
		if jc and jc.Float then
			-- ふわふわ ジャンプ：ギャラクシーは 星を のこして うきあがる、ウィンドは 羽ばたく
			pcall(function()
				self.ctx.fx:hop(player.Character, job)
				Pose.hop(player.Character, job)
			end)
			self.ctx.net:send("AirJump")
		else
			self.ctx.fx:play("jump", 1.2, 0.6)
			pcall(Pose.flip, player.Character, 0.42, 1)
		end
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
	self:_guardTick(_dt, now, hum)
	if self.frozen or now < self.stunUntil or root.Anchored then
		self:_dashEnd()
		self:_staminaTick(_dt, now)
		hum:Move(Vector3.zero, false)
		hum.Jump = false
		return
	end
	self:_pathTick(now, root)
	local busy = now < self.busyUntil
	local onGround = hum.FloorMaterial ~= Enum.Material.Air
	-- 地上で 下を 長おし ＝ ガード
	if self.guarding then
		if not self.down or not onGround or self.gp <= 0 then
			self:guardOff()
		else
			self:_dashEnd()
			self:_staminaTick(_dt, now)
			hum:Move(Vector3.zero, false)
			return
		end
	elseif self.downStraight and onGround and not busy and not self.launched and not self.holding and not self.charging
		and now - self.downT0 >= GUARD.Hold and self.gp >= GUARD.MinStart then
		self:guardOn()
		hum:Move(Vector3.zero, false)
		return
	end
	local dashing = self:_dashStep(_dt, now, busy, onGround)
	hum.WalkSpeed = (busy and onGround) and MV.AttackWalkSpeed or (MV.WalkSpeed * (hum.Parent and hum.Parent:GetAttribute("HA_Giant") and GiantConfig.Speed or 1) * ((JobConfig.get(self.ctx.state.job) or {}).Speed or 1) * (dashing and MV.Dash.Mul or 1) * (self.ctx.riding and self.ctx.riding() and PetConfig.RideSpeed or 1) * (now < (self.slowUntil or 0) and MV.SlowMul or 1) * (now < (self.boostUntil or 0) and ItemConfig.get("speed").Mul or 1))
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

----------------------------------------------------------------- ダッシュ・スタミナ
function FC:_dashStep(dt: number, now: number, busy: boolean, onGround: boolean): boolean
	local D = MV.Dash
	local req = self.dashReq
	self.dashReq = nil
	if now < (self.boostUntil or 0) then -- スピードシューズ：つかれない
		self.stamina, self.exhausted = D.Max, false
	end
	if req and not self.dashing and onGround and not busy and not self.exhausted and self.stamina >= D.MinStart then
		self.dashing = req
		self.stamina -= D.Start
		self.facing = req
		self.trailT = 0
		pcall(function()
			self.ctx.fx:dash(player.Character, req)
		end)
	end
	if self.dashing then
		if busy or self.moveX == 0 or (self.moveX > 0 and 1 or -1) ~= self.dashing or self.stamina <= 0 then
			if self.stamina <= 0 then
				self.exhausted = true
				pcall(function()
					self.ctx.fx:play("click", 0.6, 0.6)
				end)
			end
			self:_dashEnd()
		else
			self.stamina = math.max(0, self.stamina - D.Drain * dt)
			self.restAt = now + D.RegenDelay
			-- ざんぞう
			self.trailT = (self.trailT or 0) - dt
			if self.trailT <= 0 then
				self.trailT = 0.09
				pcall(function()
					self.ctx.fx:dashTrail(player.Character, self.dashing, self.ctx.state.job)
				end)
			end
		end
	end
	self:_staminaTick(dt, now)
	return self.dashing ~= nil
end

function FC:_dashEnd()
	self.dashing = nil
end

function FC:_staminaTick(dt: number, now: number)
	local D = MV.Dash
	if not self.dashing and now >= (self.restAt or 0) and self.stamina < D.Max then
		self.stamina = math.min(D.Max, self.stamina + D.Regen * dt)
	end
	if self.exhausted and self.stamina >= D.Recover then
		self.exhausted = false
	end
	self:_staminaUi(now)
end

-- 頭の 上の スタミナ バー（へっている ときだけ 出る）
function FC:_staminaUi(now: number)
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	local D = MV.Dash
	local ui = self.stUi
	if not ui or not ui.gui.Parent then
		local pg = player:FindFirstChild("PlayerGui")
		if not pg then
			return
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = "HA_Stamina"
		gui.Size = UDim2.fromOffset(74, 14)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.fromRGB(20, 10, 30)
		back.BorderSizePixel = 0
		back.Parent = gui
		local c1 = Instance.new("UICorner")
		c1.CornerRadius = UDim.new(1, 0)
		c1.Parent = back
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = Color3.new(1, 1, 1)
		st.Parent = back
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BorderSizePixel = 0
		fill.Parent = back
		local c2 = Instance.new("UICorner")
		c2.CornerRadius = UDim.new(1, 0)
		c2.Parent = fill
		gui.Parent = pg
		ui = { gui = gui, back = back, fill = fill, stroke = st, a = 1 }
		self.stUi = ui
	end
	ui.gui.Adornee = head
	local k = math.clamp(self.stamina / D.Max, 0, 1)
	ui.fill.Size = UDim2.fromScale(k, 1)
	local col
	if self.exhausted then
		col = (math.floor(now * 6) % 2 == 0) and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(150, 30, 40)
	elseif k < 0.35 then
		col = Color3.fromRGB(255, 190, 50)
	else
		col = Color3.fromRGB(110, 255, 120)
	end
	ui.fill.BackgroundColor3 = col
	-- まんたんの ときは きえる
	local want = (k >= 0.999 and not self.dashing) and 1 or 0
	ui.a += (want - ui.a) * 0.15
	ui.gui.Enabled = ui.a < 0.98 and head ~= nil
	ui.back.BackgroundTransparency = 0.2 + ui.a * 0.8
	ui.fill.BackgroundTransparency = ui.a
	ui.stroke.Transparency = ui.a
end

function FC:_physics(dt: number)
	local _, hum, root = self:parts()
	if not hum or not root or root.Anchored then
		return
	end
	local now = os.clock()
	local p = root.Position
	local v = root.AssemblyLinearVelocity
	local onGround = hum.FloorMaterial ~= Enum.Material.Air
	-- 着地したら 上＋必殺が もどる
	if self.recoverUsed and onGround and v.Y <= 5 and now - self.recoverT > 0.25 then
		self.recoverUsed = false
	end
	-- 急降下わざの 着地（スライムは ボヨンと はねる）
	local dv = self.diving
	if dv then
		if now > dv.untilT or self.launched then
			self.diving = nil
			dv = nil
		elseif dv.on and onGround then
			local b = dv.mv.Bounce
			self.diving = nil
			dv = nil
			if b then
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
				v = Vector3.new(self.moveX * 14, b, 0)
			else
				v = Vector3.new(0, v.Y, 0)
			end
		end
	end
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
	else
		-- ふわふわ タイプは ゆっくり おちる
		local jc = JobConfig.get(self.ctx.state.job)
		if jc and jc.Float and not dv and hum.FloorMaterial == Enum.Material.Air and v.Y < -jc.Float then
			v = Vector3.new(v.X, math.max(v.Y, -jc.Float), 0)
		end
	end
	-- じぶんの ジャンプ・上わざ だけでは 上の 場外に 出ない（吹っとばされた ときは べつ）
	if self.launched or onGround then
		self.selfRise = false
	elseif self.selfRise and v.Y > 0 and p.Y > self.center.Y + self.blastTop - 8 then
		v = Vector3.new(v.X, 0, 0)
	end
	-- 吸いつきの すべりは 相手の 手前で 止める
	local ms = self.magnetStop
	if ms then
		if now > ms.untilT or self.launched then
			self.magnetStop = nil
		elseif (p.X - ms.x) * ms.dir >= 0 then
			v = Vector3.new(0, v.Y, 0)
			self.magnetStop = nil
		end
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
	local feet = p.Y - FC.legs(hum, root)
	if now - self.dropReq < 0.15 and not self.launched and hum.FloorMaterial ~= Enum.Material.Air then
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
			-- いちど のったら 少し しずんでも 床の まま（着地の いきおいで すりぬけない）
			local solid = now >= self.dropUntil and feet >= top - (s.CanCollide and 1.4 or 0.6) and v.Y <= 1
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

-- こしの 中心から 足の うらまで。せの 高さは アバターで ちがう（きめうちに すると 低い 人が 足場に のれない）
function FC.legs(hum: Humanoid, root: BasePart): number
	if hum.RigType == Enum.HumanoidRigType.R6 then
		return hum.HipHeight + root.Size.Y / 2 + 2
	end
	return hum.HipHeight + root.Size.Y / 2
end

----------------------------------------------------------------- サーバーから
function FC:onLaunch(info: any)
	if self.ctx.riding and self.ctx.riding() then
		self.ctx:setRide(false)
	end
	local _, hum, root = self:parts()
	if not hum or not root then
		return
	end
	local now = os.clock()
	if self.guarding then
		self:guardOff(true)
	end
	self.stunUntil = now + (info.stun or 0.2)
	if typeof(info.slow) == "number" then
		self.slowUntil = self.stunUntil + info.slow
	end
	self.path = nil -- 吹っとばされる まえには もどれない
	self.busyUntil = 0
	self:_chargeCancel()
	self.buffer = nil
	self.lastKey = nil
	self.launched = true
	self.stopX = info.stopX == true
	self.hoverUntil = 0
	self.diving = nil
	self.selfRise = false
	-- 吹っとばされたら 空中ジャンプと 上＋必殺が もどる
	self.recoverUsed = false
	self.airJumps = JobConfig.airJumps(self.ctx.state and self.ctx.state.job, MV.MaxAirJumps)
	local vel: Vector3 = info.vel
	-- つよい 当たりだけ たおれて 回る。よわい 当たり（ジャブ など）は 立ったまま のけぞる
	local tumble = vel.Magnitude >= (GameConfig.Knockback.TumbleSpeed or 0)
	self.tumble = tumble
	hum.PlatformStand = tumble
	if root.Anchored and self.stopToken then
		self.stopLaunch = Vector3.new(vel.X, vel.Y, 0)
	end
	if tumble then
		root.AssemblyAngularVelocity = Vector3.new(0, 0, (vel.X > 0 and -1 or 1) * math.min(20, vel.Magnitude / 6))
	else
		-- 当てた ほうを むいて まっすぐ 立つ
		local face = vel.X > 0 and -1 or 1
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(face, 0, 0))
	end
	root.AssemblyLinearVelocity = Vector3.new(vel.X, vel.Y, 0)
	-- 当たった しゅんかん 一瞬 止まってから とぶ
	self:hitStop(vel.Magnitude > 95 and 0.1 or 0.06, Vector3.new(vel.X, vel.Y, 0))
end

----------------------------------------------------------------- ガード
function FC:guardOn()
	if self.guarding then
		return
	end
	self.guarding = true
	self.dashReq = nil
	self.buffer = nil
	self.ctx.net:send("Guard", true)
	local jc = JobConfig.get(self.ctx.state and self.ctx.state.job)
	pcall(function()
		Pose.sustain(player.Character, "guard")
		self.ctx.fx:guardOn(player.Character, jc and jc.Color, self.gp)
	end)
end

-- quiet … サーバーが もう といて いる（おくらない）
function FC:guardOff(quiet: boolean?)
	if not self.guarding then
		return
	end
	self.guarding = false
	if not quiet then
		self.ctx.net:send("Guard", false)
	end
	pcall(function()
		Pose.release(player.Character)
		self.ctx.fx:guardOff(player.Character)
	end)
end

-- ゲージ（サーバーと おなじ けいさんで 先に うごかす）
function FC:_guardTick(dt: number, now: number, _hum: Humanoid)
	if self.guarding then
		self.gp = math.max(0, self.gp - GUARD.Drain * dt)
		pcall(function()
			self.ctx.fx:guardSet(player.Character, self.gp)
		end)
	elseif self.gp < GUARD.Max then
		self.gp = math.min(GUARD.Max, self.gp + GUARD.Regen * dt)
	end
end

-- サーバーから：うけた／ブレイク／とけた
function FC:onGuard(info: any)
	local now = os.clock()
	if typeof(info.gp) == "number" then
		self.gp = info.gp
	end
	local _, hum, root = self:parts()
	if info.broke then
		self:guardOff(true)
		self.stunUntil = now + (info.stun or GUARD.BreakStun)
		self.busyUntil = 0
		self.buffer = nil
		if root then
			root.AssemblyLinearVelocity = Vector3.new(0, 22, 0)
		end
		pcall(function()
			Pose.emote(player.Character, "cry", info.stun or GUARD.BreakStun)
		end)
	elseif info.block then
		self.stunUntil = now + (info.stun or GUARD.BlockStun)
		if root and hum then
			local v = root.AssemblyLinearVelocity
			local push = Vector3.new(info.push or 0, v.Y, 0)
			root.AssemblyLinearVelocity = push
			-- うけた しゅんかん 一瞬 止まって、あとずさり
			self:hitStop(0.05, push)
		end
	elseif info.on == false and self.guarding then
		self:guardOff(true)
	end
end

function FC:onRespawn(info: any)
	self:guardOff(true)
	self.gp = GUARD.Max
	self.slowUntil = 0
	self.path = nil
	self.center = info.center or self.center
	self.recoverUsed = false
	self.diving = nil
	self.selfRise = false
	local st = info.stageId and StageConfig.get(info.stageId)
	if st then
		self.blastTop = st.Blast.Top
	end
	self.invulnUntil = os.clock() + (info.invuln or 0)
	self:_chargeCancel()
	self.launched = false
	self.stunUntil = 0
	self.busyUntil = 0
	self.airJumps = JobConfig.airJumps(self.ctx.state and self.ctx.state.job, MV.MaxAirJumps)
	local char, hum, root = self:parts()
	if hum then
		hum.PlatformStand = false
		self:_resetAnim(char, hum, root)
	end
	if root and info.pos then
		local pos: Vector3 = info.pos
		self.facing = (pos.X - self.center.X) > 0 and -1 or 1
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(self.facing, 0, 0))
	end
end

-- からだの じょうたいと 歩きアニメを 入れなおす。
-- 退会・観戦で ながく 空中に 止められた あとは、歩いても 直立の まま すべる ことが あるため
function FC:_resetAnim(char: Model?, hum: Humanoid, root: BasePart?)
	task.spawn(function()
		-- サーバーの「固定」が とけるまで まつ（さいだい 2秒）
		local t0 = os.clock()
		while root and root.Anchored and os.clock() - t0 < 2 do
			task.wait(0.05)
		end
		if not hum.Parent or (root and root.Anchored) then
			return
		end
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
		local an = char and char:FindFirstChild("Animate")
		if an and an:IsA("BaseScript") then
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				for _, t in animator:GetPlayingAnimationTracks() do
					t:Stop(0)
				end
			end
			an.Enabled = false
			an.Enabled = true
		end
	end)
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
