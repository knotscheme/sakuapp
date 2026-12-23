--!strict
-- よこから 見る カメラ。しあい中は 全員が 入るように 自動で ズーム。
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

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
	return self
end

-- つよい 一撃：止まって いる あいだ グッと よって、なめらかに もどる
function Cam:punch(pos: Vector3, hold: number)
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
	-- けっか画面：その 人を 画面の 左下に 大きく（上は つばさと 星）
	local hero = self.hero
	local hr = hero and os.clock() < hero.till and hero.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hr then
		local at = hr.Position + Vector3.new(2.57 * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y), 1.9, 0)
		local want = CFrame.lookAt(at + Vector3.new(0, 0.6, 12.5), at)
		self.cur = self.cur and (self.cur :: CFrame):Lerp(want, 1 - math.exp(-7 * dt)) or want
		cam.FieldOfView = 50
		cam.CFrame = self.cur :: CFrame
		return
	end
	local c = self.center
	local pts = {}
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if self.mode == "match" then
		for _, f in self.ctx.state.fighters or {} do
			if not f.dead and not f.out then
				local m = self:modelOf(f.id)
				local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and not r.Anchored then
					local d = r.Position - c
					-- 場外の 近くまで 追いかける
					if math.abs(d.X) < self.blast.X - 6 and d.Y > self.blast.Bottom + 6 and d.Y < self.blast.Top - 6 then
						table.insert(pts, r.Position)
					end
				end
			end
		end
	elseif me and not me.Anchored then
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
		local mp = me and not me.Anchored and me.Position or nil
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
		-- ステージの まんなかに すこしだけ よせる
		mid = mid:Lerp(Vector3.new(c.X, c.Y + 6, 0), 0.08)
		target = Vector3.new(mid.X, mid.Y + 3, c.Z)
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
	local want = CFrame.lookAt(target + Vector3.new(0, dist * 0.12, dist), target)
	if not self.cur then
		self.cur = want
	else
		local k = 1 - math.exp(-6 * dt)
		self.cur = (self.cur :: CFrame):Lerp(want, k)
	end
	local shake = self.ctx.fx:takeShake(dt)
	-- 一撃の ズーム
	local fov, aim = 50, Vector3.zero
	local pt = self.punchT
	if pt then
		local t = os.clock() - pt
		local hold = self.punchHold or 0.1
		local k = t < 0.04 and t / 0.04 or 1 - math.clamp((t - hold) / 0.3, 0, 1)
		if t > hold + 0.35 then
			self.punchT = nil
			k = 0
		end
		k = math.clamp(k, 0, 1)
		k = k * k * (3 - 2 * k)
		fov -= 7 * k
		local d = (self.punchAt :: Vector3) - (self.cur :: CFrame).Position
		aim = Vector3.new(math.clamp(d.X, -14, 14), math.clamp(d.Y, -8, 8), 0) * 0.18 * k
	end
	cam.FieldOfView = fov
	cam.CFrame = (self.cur :: CFrame) + shake + aim
end

return Cam
