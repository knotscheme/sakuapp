--!strict
-- よこから 見る カメラ。しあい中は 全員が 入るように 自動で ズーム。
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Cam = {}
Cam.__index = Cam

function Cam.new(ctx: any)
	local self = setmetatable({}, Cam)
	self.ctx = ctx
	self.center = Vector3.new(0, 60, 0)
	self.blast = { X = 100, Top = 90, Bottom = -40 }
	self.mode = "lobby"
	self.cur = nil :: CFrame?
	self.models = {} :: { [number]: Model }
	self.lastScan = 0
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 50
	RunService:BindToRenderStep("HA_Camera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		self:_step(dt)
	end)
	self:_input()
	return self
end

-- つよい 一撃：止まって いる あいだ すこし よって、なめらかに もどる
-- よい 防止：しあい中だけ・つづけては よらない（PUNCH_GAP 秒）・設定「画面のゆれ」OFF なら よらない
local PUNCH_GAP = 1.2
function Cam:punch(pos: Vector3, hold: number)
	if self.mode ~= "match" or self.ctx.fx.shakeOff or os.clock() - (self.punchLast or -9) < PUNCH_GAP then
		return
	end
	self.punchLast = os.clock()
	self.punchAt = pos
	self.punchT = os.clock()
	self.punchHold = hold
end

-- 奥義の ときに 少しだけ よる
function Cam:focus(model: Model?, t: number)
	self.focusModel = model
	self.focusUntil = os.clock() + t
end

-- after 秒 あとから t 秒 ひく（奥義の 大演出）
function Cam:wide(after: number, t: number)
	self.wideFrom = os.clock() + after
	self.wideTo = self.wideFrom + t
end

function Cam:setArena(mode: string, center: Vector3, blast: any)
	self:_backBack()
	self.backTry = 0
	self.yaw = nil
	self.mode = mode
	self.center = center
	self.blast = blast
	self.cur = nil
end

-- FighterId → モデル
function Cam:modelOf(id: number): Model?
	local m = self.models[id]
	if m and m.Parent then
		return m
	end
	if id > 0 then
		local p = Players:GetPlayerByUserId(id)
		if p and p.Character then
			self.models[id] = p.Character
			return p.Character
		end
	else
		local bots = workspace:FindFirstChild("Bots")
		if bots then
			for _, c in bots:GetChildren() do
				if c:GetAttribute("FighterId") == id then
					self.models[id] = c :: Model
					return c :: Model
				end
			end
		end
	end
	return nil
end

-- 3Dカメラ（設定「カメラ」）。あそびかた・当たりは 横スクロールの まま、ななめ 上から 立体的に うつす
-- YAW … よこへ 回りこむ 角度、SWAY … 立って いる 場所で ゆっくり かわる 分、ORBIT … 奥義で 回りこむ 分（ゆれ OFF なら なし）
local YAW, SWAY, PITCH, ORBIT = 17, 7, 13, 12
function Cam:set3D(on: boolean)
	self.is3D = on
	self.yaw = nil
	self.userYaw, self.userPitch = nil, nil
	if not on then
		self:_backBack()
	end
end

-- 自分で まわす（3D の とき だけ）：画面の あいて いる ところを ドラッグ。PC は ホイールの ボタンを おしながら 動かす
--  向きは ふつうの Roblox の カメラと おなじ（右へ なぞると 右を むく・下へ なぞると 上から 見おろす）。まわりこめるのは 正面から 左右 65度まで（うらから 見ると 左右の 操作が ぎゃくに なる）
--  2回 つづけて ポンと さわると もとの 角度に もどる
local TURN, TILT = 65, { 3, 40 }
function Cam:drag(dx: number, dy: number)
	if not self.is3D or self.show then
		return
	end
	self.userYaw = math.clamp((self.userYaw or self.yaw or YAW) - dx * 0.25, -TURN, TURN)
	self.userPitch = math.clamp((self.userPitch or PITCH) + dy * 0.15, TILT[1], TILT[2])
	self.dragT = os.clock()
end

-- ズーム（横・3D どちらでも）：2本指で ひろげる＝大きく、つまむ＝ひく。PC は ホイール。k … 1 より 大きいと よる
local ZOOM = { 0.6, 1.7 }
function Cam:zoomBy(k: number)
	if self.show or k ~= k or k <= 0 then
		return
	end
	self.userZoom = math.clamp((self.userZoom or 1) / k, ZOOM[1], ZOOM[2])
	self.dragT = os.clock()
end

function Cam:dragReset()
	self.userYaw, self.userPitch, self.userZoom = nil, nil, nil
end

function Cam:_input()
	type Finger = { io: InputObject, last: Vector3, from: Vector3, t: number, stick: boolean }
	local fingers: { Finger } = {} -- カメラに つかう 指（さいだい 2本）。stick … 左下（移動の スティック）で はじまった
	local pan: Finger? = nil -- まわして いる 指（PC は ホイールの ボタン）
	local gap: number? = nil -- 2本指の あいだ
	local tapAt, tapPos, pinched = -9, Vector3.zero, false
	local function flat(v: Vector3): Vector2
		return Vector2.new(v.X, v.Y)
	end
	local function find(io: InputObject): (Finger?, number)
		for i, f in fingers do
			if f.io == io then
				return f, i
			end
		end
		return nil, 0
	end
	UserInputService.InputBegan:Connect(function(io, gp)
		if gp then
			return
		end
		local touch = io.UserInputType == Enum.UserInputType.Touch
		if not touch and io.UserInputType ~= Enum.UserInputType.MouseButton3 then
			return
		end
		local vp = workspace.CurrentCamera.ViewportSize
		local f: Finger = { io = io, last = io.Position, from = io.Position, t = os.clock(), stick = touch and io.Position.X < vp.X * 0.42 and io.Position.Y > vp.Y * 0.3 }
		if touch and #fingers < 2 then
			-- 歩きながら もう 1本で さわった ときは ズームに しない（ほぼ 同時に おいた ときだけ 2本指）
			local a = fingers[1]
			table.insert(fingers, f)
			if a and (not (a.stick or f.stick) or f.t - a.t < 0.3) then
				gap = (flat(a.last) - flat(f.last)).Magnitude
				pinched = true
			end
		end
		if not pan and not f.stick then
			pan = f
		end
	end)
	UserInputService.InputChanged:Connect(function(io, gp)
		if io.UserInputType == Enum.UserInputType.MouseWheel then
			if not gp then
				self:zoomBy(1.12 ^ io.Position.Z)
			end
			return
		end
		local f = find(io)
		if f then
			f.last = io.Position
		end
		if gap and #fingers == 2 then
			if f then
				local d = (flat(fingers[1].last) - flat(fingers[2].last)).Magnitude
				self:zoomBy(math.max(d, 20) / math.max(gap :: number, 20))
				gap = d
			end
			return
		end
		local p = pan
		if p and (io == p.io or p.io.UserInputType == Enum.UserInputType.MouseButton3 and io.UserInputType == Enum.UserInputType.MouseMovement) then
			local at = (p :: any).pos or p.from
			;(p :: any).pos = io.Position
			self:drag(io.Position.X - at.X, io.Position.Y - at.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		local f, i = find(io)
		if f then
			table.remove(fingers, i)
			gap = nil
			-- のこった 指で まわす ときに とばない
			for _, o in fingers do
				(o :: any).pos = o.last
			end
		end
		local p = pan
		if not p or p.io ~= io then
			return
		end
		pan = nil
		if #fingers == 0 and not pinched and (io.Position - p.from).Magnitude < 12 then
			if os.clock() - tapAt < 0.35 and (io.Position - tapPos).Magnitude < 60 then
				self:dragReset()
			end
			tapAt, tapPos = os.clock(), io.Position
		end
		if #fingers == 0 then
			pinched = false
		end
	end)
end

-- 背景の 絵を もとの いち・大きさへ
function Cam:_backBack()
	local b = self.back
	if b and b.p.Parent then
		b.p.Size, b.p.CFrame = b.size, b.cf
	end
	self.back = nil
end

-- 背景の 絵は いつも カメラの 正面を むかせる（ななめから 見ても 平らに 見えない・端が 切れない）
function Cam:_backFace(cf: CFrame, dist: number)
	local b = self.back
	if not (b and b.p.Parent) then
		self.back = nil
		if os.clock() < (self.backTry or 0) then
			return
		end
		self.backTry = os.clock() + 1
		local arenas = workspace:FindFirstChild("Stages")
		for _, m in arenas and arenas:GetChildren() or {} do
			local p = m:FindFirstChild("Backdrop", true)
			if p and p:IsA("BasePart") and math.abs(p.Position.X - self.center.X) < 20 and math.abs(p.Position.Z - self.center.Z) < 120 and math.abs(p.Position.Y - self.center.Y) < 80 then
				b = { p = p, size = p.Size, cf = p.CFrame }
				self.back = b
				p.Size = Vector3.new(p.Size.X * 1.4, p.Size.Y * 1.4, p.Size.Z)
				break
			end
		end
		if not b then
			return
		end
	end
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	local far = dist + 95
	-- 歩くと すこしだけ ずれる（遠くに ある 感じ）
	local side = math.clamp((self.center.X - cf.Position.X) * 0.35, -45, 45)
	local at = cf.Position + look * far + cf.RightVector * side
	at = Vector3.new(at.X, b.cf.Position.Y - 12, at.Z)
	b.p.CFrame = CFrame.lookAt(at, at + look)
end

-- 追いかけて いい からだ？ Anchored … たおれて まって いる 人は 追わない。
-- ただし 当たった ときの「手ごたえ」でも 一瞬 Anchored に なる。そこで 目を はなすと 画面が 中央へ とんで 大きく ゆれるので、しばらくは 追いつづける
local HOLD = 1.2
function Cam:_live(root: BasePart): boolean
	local free = self.free or setmetatable({}, { __mode = "k" })
	self.free = free
	local now = os.clock()
	if not root.Anchored then
		free[root] = now
		return true
	end
	return now - (free[root] or -9) < HOLD
end

function Cam:_step(dt: number)
	local cam = workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	-- アバターショップの 舞台
	local show = self.show
	if show then
		show.dist += (show.want - show.dist) * (1 - math.exp(-5 * dt))
		local at = show.at + Vector3.new(0, (show.dist - 17) * 0.2, 0)
		cam.FieldOfView = 50
		cam.CFrame = CFrame.lookAt(at + Vector3.new(0, show.dist * 0.1, show.dist), at) + self.ctx.fx:takeShake(dt)
		return
	end
	-- 決着リプレイ
	local film = self.film and self.film(dt)
	if film then
		cam.FieldOfView = 50
		cam.CFrame = film
		self.cur = film
		return
	end
	-- けっか画面：その 人を 画面の 左下に 大きく（上は つばさと 星）
	local hero = self.hero
	local hr = hero and os.clock() < hero.till and hero.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hr then
		-- 星と リボンの 下に ちょうど おさまる 大きさ（ResultUI の HEAD と おなじ よこ いち）
		local at = hr.Position + Vector3.new(2.75 * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y), 3.3, 0)
		local want = CFrame.lookAt(at + Vector3.new(0, 0.6, 15.5), at)
		self.cur = self.cur and (self.cur :: CFrame):Lerp(want, 1 - math.exp(-7 * dt)) or want
		cam.FieldOfView = 50
		cam.CFrame = self.cur :: CFrame
		return
	end
	local c = self.center
	local pts = {}
	local giant = false -- 巨大戦：からだが 入りきる ように すこし 引く
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if self.mode == "match" then
		for _, f in self.ctx.state.fighters or {} do
			if not f.dead and not f.out then
				local m = self:modelOf(f.id)
				local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and self:_live(r) then
					if f.maxHp and not f.boss then
						giant = true
					end
					local d = r.Position - c
					-- 場外の 近くまで 追いかける
					if math.abs(d.X) < self.blast.X - 6 and d.Y > self.blast.Bottom + 6 and d.Y < self.blast.Top - 6 then
						table.insert(pts, r.Position)
					end
				end
			end
		end
	elseif me and self:_live(me) then
		table.insert(pts, me.Position)
	end
	if #pts == 0 then
		table.insert(pts, c + Vector3.new(0, 6, 0))
	end
	local lo, hi = pts[1], pts[1]
	for _, p in pts do
		lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), 0)
		hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), 0)
	end
	local mid = (lo + hi) / 2
	local w = hi.X - lo.X
	local h = hi.Y - lo.Y
	local dist
	local target
	if self.mode == "match" then
		local mp = me and self:_live(me) and me.Position or nil
		if mp then
			-- じぶん中心：じぶんの 近く（よこ 34・たて 22 まで）の 相手だけ 画面に 入れる
			lo, hi = Vector3.new(mp.X, mp.Y, 0), Vector3.new(mp.X, mp.Y, 0)
			for _, p in pts do
				local q = Vector3.new(math.clamp(p.X, mp.X - 34, mp.X + 34), math.clamp(p.Y, mp.Y - 22, mp.Y + 22), 0)
				lo = Vector3.new(math.min(lo.X, q.X), math.min(lo.Y, q.Y), 0)
				hi = Vector3.new(math.max(hi.X, q.X), math.max(hi.Y, q.Y), 0)
			end
			w, h = hi.X - lo.X, hi.Y - lo.Y
			mid = ((lo + hi) / 2):Lerp(Vector3.new(mp.X, mp.Y, 0), 0.4)
			dist = math.clamp(math.max(w * 0.75, h * 1.35) + 14, 21, 52)
		else
			dist = math.clamp(math.max(w * 0.8, h * 1.45) + 20, 30, 72)
		end
		if giant then
			dist = math.min(dist + 5, 58)
		end
		-- ステージの まんなかに すこしだけ よせる
		mid = mid:Lerp(Vector3.new(c.X, c.Y + 6, 0), 0.08)
		-- 下の ％カードに 足もとが かくれない ように、キャラを 画面の まん中より 少し 上に うつす
		target = Vector3.new(mid.X, mid.Y + 3 - dist * 0.08, c.Z)
	else
		dist = 25
		target = Vector3.new(mid.X, mid.Y + 4, c.Z)
	end
	local now = os.clock()
	if now > (self.wideFrom or math.huge) and now < (self.wideTo or 0) and dist < 38 then
		dist = 38
		target += Vector3.new(0, 4, 0)
	end
	local fm = self.focusModel
	if fm and os.clock() < (self.focusUntil or 0) then
		local fr = fm:FindFirstChild("HumanoidRootPart") :: BasePart?
		if fr then
			target = target:Lerp(Vector3.new(fr.Position.X, fr.Position.Y + 2, c.Z), 0.75)
			dist = math.min(dist, 24)
		end
	end
	-- 自分の ズーム（奥義の 大演出の あいだは よせない）
	local uz = self.userZoom
	if uz then
		if now > (self.wideFrom or math.huge) and now < (self.wideTo or 0) then
			uz = math.max(uz, 1)
		end
		dist = math.clamp(dist * uz, 13, 72)
	end
	local want = CFrame.lookAt(target + Vector3.new(0, dist * 0.12, dist), target)
	if self.is3D then
		-- 右に いる ときは 右から、左に いる ときは 左から 少し 多めに。よわない ように とても ゆっくり
		local k = math.clamp((target.X - c.X) / 45, -1, 1)
		local yw = YAW + SWAY * k
		if fm and now < (self.focusUntil or 0) and not self.ctx.fx.shakeOff then
			yw += ORBIT
		end
		-- 自分で まわした 角度は その まま のこる
		yw = self.userYaw or yw
		local turning = now - (self.dragT or -9) < 1
		local rate = 1 - math.exp((turning and -20 or self.userYaw and -8 or -1.6) * dt)
		self.yaw = self.yaw and self.yaw + (yw - self.yaw) * rate or yw
		self.pitch = self.pitch or PITCH
		self.pitch += ((self.userPitch or PITCH) - self.pitch) * rate
		local ry, rx = math.rad(self.yaw), math.rad(self.pitch)
		local off = Vector3.new(math.sin(ry) * math.cos(rx), math.sin(rx), math.cos(ry) * math.cos(rx)) * dist * 1.02
		want = CFrame.lookAt(target + off, target)
	end
	if not self.cur then
		self.cur = want
	else
		local k = 1 - math.exp((now - (self.dragT or -9) < 0.4 and -18 or -6) * dt)
		self.cur = (self.cur :: CFrame):Lerp(want, k)
	end
	-- ホームでは ゆれを ごく 小さく（ほかの 人の わざで よわない ように）
	local shake = self.ctx.fx:takeShake(dt) * (self.mode == "match" and 1 or 0.25)
	-- 一撃の ズーム
	local fov, aim = 50, Vector3.zero
	local pt = self.punchT
	if pt then
		local t = os.clock() - pt
		local hold = self.punchHold or 0.1
		local k = t < 0.1 and t / 0.1 or 1 - math.clamp((t - math.max(hold, 0.1)) / 0.4, 0, 1)
		if t > math.max(hold, 0.1) + 0.45 then
			self.punchT = nil
			k = 0
		end
		k = math.clamp(k, 0, 1)
		k = k * k * (3 - 2 * k)
		fov -= 3.5 * k
		local d = (self.punchAt :: Vector3) - (self.cur :: CFrame).Position
		aim = Vector3.new(math.clamp(d.X, -14, 14) * 0.05 * k, 0, 0)
	end
	cam.FieldOfView = fov
	cam.CFrame = (self.cur :: CFrame) + shake + aim
	if self.is3D then
		self:_backFace(self.cur :: CFrame, dist)
	end
end

return Cam
