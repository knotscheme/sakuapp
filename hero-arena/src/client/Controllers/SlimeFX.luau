--!strict
-- スライム・ラッシュの 見た目：サーバーの ボールに ペットの スライムの からだを かぶせる（じぶんの 画面だけ）
--  * はねる・着地で つぶれる・ふだんも ゆらゆら・まばたき
--  * 当たると 白く 光って ぷるん、たおすと はじけて コインが 飛び出す
--  * コインは 画面の カウンターへ すいこまれて「チャリン」
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FarmConfig = require(Shared:WaitForChild("Config"):WaitForChild("FarmConfig"))

local SlimeFX = {}
SlimeFX.__index = SlimeFX

local COLORS: { [string]: any } = {}
for _, c in FarmConfig.Colors do
	COLORS[c.Id] = c
end

local GOLD = Color3.fromRGB(255, 205, 40)

local function mk(size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Ball
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local PETS = Shared:FindFirstChild("PetMeshes")
local PARTS = { "Body", "Eyes", "Sleep", "Crown", "Jewels", "Gems", "Orbs" }
local function still(t: MeshPart): MeshPart
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

function SlimeFX.new(ctx: any)
	local self = setmetatable({}, SlimeFX)
	self.ctx = ctx
	self.views = {} :: { [BasePart]: any }
	self.bits = {} :: { any }
	self.folder = Instance.new("Folder")
	self.folder.Name = "SlimeView"
	self.folder.Parent = workspace
	self.chain = 0
	self.chainAt = 0
	local function hook(root: Instance)
		self.root = root
		local function watch(d: Instance)
			if d:IsA("BasePart") and d:GetAttribute("R") then
				self:_add(d)
			end
		end
		for _, d in root:GetDescendants() do
			watch(d)
		end
		root.DescendantAdded:Connect(watch)
		root.DescendantRemoving:Connect(function(d)
			if d:IsA("BasePart") then
				self:_drop(d)
			end
		end)
	end
	local found = workspace:FindFirstChild("Slimes")
	if found then
		hook(found)
	else
		task.spawn(function()
			local r = workspace:WaitForChild("Slimes", 60)
			if r then
				hook(r)
			end
		end)
	end
	RunService.RenderStepped:Connect(function(dt)
		self:_step(math.min(dt, 0.05))
	end)
	return self
end

----------------------------------------------------------------- からだ
function SlimeFX:_add(src: BasePart)
	if self.views[src] then
		return
	end
	local r = tonumber(src:GetAttribute("R")) or 1.6
	local col = COLORS[tostring(src:GetAttribute("Color"))] or FarmConfig.Colors[1]
	local big = src:GetAttribute("Big") == true
	-- ペットの スライムと おなじ モデル。大きい 方は 王かんの キングスライム（コイン ＋5 の しるし）
	local kind = big and "slime2" or "slime"
	local set = PETS and PETS:FindFirstChild(kind)
	if not set then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Slime"
	local parts: { [string]: any } = {}
	for _, n in PARTS do
		local t = set:FindFirstChild(n)
		if t and t:IsA("MeshPart") then
			local p = still(t)
			p.TextureID = (col.Tex and col.Tex[kind]) or t.TextureID
			p.Transparency = n == "Sleep" and 1 or 0
			p.Parent = m
			parts[n] = { p = p, size = t.Size, off = t:GetAttribute("Off") or Vector3.zero }
		end
	end
	if not parts.Body then
		m:Destroy()
		return
	end
	parts.Body.p.Transparency = 0.12
	parts.Body.p.Reflectance = 0.04
	parts.Body.p.CastShadow = true
	-- 当たった しゅんかんの 白い 光
	local flash = still(set:FindFirstChild("Body") :: MeshPart)
	flash.TextureID = ""
	flash.Material = Enum.Material.Neon
	flash.Transparency = 1
	flash.Parent = m
	m.Parent = self.folder
	self.views[src] = {
		src = src,
		model = m,
		parts = parts,
		flash = flash,
		crown = parts.Crown,
		r = r,
		s = 2 * r / (if big then 2.7 else 1.98), -- 当たりの ボールと おなじ 大きさ
		col = col,
		k = 0.25, -- つぶれ（+ たて長 / - ぺちゃんこ）
		kv = 0,
		lastVy = 0,
		look = 0,
		phase = math.random() * 10,
		blinkAt = os.clock() + 1 + math.random() * 3,
		flashUntil = 0,
		born = os.clock(),
	}
end

function SlimeFX:_drop(src: BasePart)
	local v = self.views[src]
	if v then
		self.views[src] = nil
		v.model:Destroy()
	end
end

function SlimeFX:_step(dt: number)
	local now = os.clock()
	for src, v in self.views do
		if not src.Parent then
			self:_drop(src)
			continue
		end
		local p = src.Position
		local vel = src.AssemblyLinearVelocity
		local r = v.r
		-- 着地で ぺちゃっ
		if v.lastVy < -18 and vel.Y > -4 then
			v.kv -= math.clamp(-v.lastVy / 55, 0.4, 1.6) * 4
		end
		v.lastVy = vel.Y
		local target = math.clamp(vel.Y / 110, -0.25, 0.3)
		v.kv += ((target - v.k) * 140 - v.kv * 9) * dt
		v.k = math.clamp(v.k + v.kv * dt, -0.45, 0.5)
		local wob = math.sin(now * 7 + v.phase) * 0.05
		local sy = 1 + v.k + wob
		local sx = 1 / math.sqrt(math.max(0.3, sy))
		-- 生まれた ときは ぷくっと ふくらむ
		local grow = math.clamp((now - v.born) / 0.25, 0, 1)
		grow = 1 - (1 - grow) ^ 3
		-- 見る むき（うごく ほうへ）。足もとは ボールの 下
		local lk = math.clamp(vel.X / 14, -1, 1)
		v.look += (lk - v.look) * math.min(1, dt * 8)
		local cf = CFrame.new(p - Vector3.new(0, r, 0)) * CFrame.Angles(0, v.look * 0.7, math.sin(now * 3.1 + v.phase) * 0.03)
		local sc = Vector3.new(sx, sy, sx) * v.s * grow
		-- まばたき
		local blink = 1
		if now >= v.blinkAt then
			if now < v.blinkAt + 0.12 then
				blink = 0.12
			else
				v.blinkAt = now + 1.5 + math.random() * 3.5
			end
		end
		local stunned = now < v.flashUntil
		for n, t in v.parts do
			local s = sc
			if n == "Eyes" then
				s = Vector3.new(sc.X, sc.Y * blink, sc.Z)
				t.p.Transparency = stunned and 1 or 0
			elseif n == "Sleep" then
				t.p.Transparency = stunned and 0 or 1
			end
			t.p.Size = t.size * s
			t.p.CFrame = cf * CFrame.new(t.off * sc)
		end
		-- 当たった しゅんかん 白く
		local body = v.parts.Body
		v.flash.Transparency = stunned and now < v.flashUntil - 0.33 and 0.15 or 1
		v.flash.Size = body.p.Size * 1.03
		v.flash.CFrame = body.p.CFrame
	end
	-- とびちる しずく・コイン
	for i = #self.bits, 1, -1 do
		local b = self.bits[i]
		local u = (now - b.t0) / b.life
		if u >= 1 or not b.p.Parent then
			b.p:Destroy()
			table.remove(self.bits, i)
			continue
		end
		b.vel += Vector3.new(0, -b.g * dt, 0)
		b.pos += b.vel * dt
		b.spin += dt * (b.spinSpeed or 0)
		b.p.CFrame = CFrame.new(b.pos) * CFrame.Angles(0, b.spin, b.roll or 0)
		if b.shrink then
			b.p.Size = b.size * math.max(0.05, 1 - u ^ 2)
		end
	end
end

function SlimeFX:_viewById(id: number): any
	for src, v in self.views do
		if src:GetAttribute("Id") == id then
			return v
		end
	end
	return nil
end

----------------------------------------------------------------- 当たった・はじけた
function SlimeFX:hit(info: any)
	local v = self:_viewById(tonumber(info.id) or -1)
	if v then
		v.flashUntil = os.clock() + 0.42
		v.kv += 6
	end
end

function SlimeFX:pop(info: any)
	local pos: Vector3 = info.pos
	local col = COLORS[tostring(info.color)] or FarmConfig.Colors[1]
	local big = info.big == true
	-- しずくが とびちる
	local n = big and 18 or 11
	local set = PETS and PETS:FindFirstChild("slime")
	local drop = set and set:FindFirstChild("Drop") :: MeshPart?
	for _ = 1, n do
		local s = (big and 0.9 or 0.6) * (0.6 + math.random() * 0.7)
		local p = drop and still(drop) or mk(Vector3.one, col.Body)
		p.Size *= s
		if drop and col.Tex then
			local mp = p :: MeshPart
			mp.TextureID = col.Tex.slime
		end
		p.Parent = self.folder
		local a = math.random() * math.pi * 2
		local sp = 14 + math.random() * 18
		table.insert(self.bits, { p = p, pos = pos, vel = Vector3.new(math.cos(a) * sp, math.abs(math.sin(a)) * sp + 10, math.random(-2, 2)), g = 90, t0 = os.clock(), life = 0.55 + math.random() * 0.25, spin = 0, size = p.Size, shrink = true })
	end
	-- わっかの 光
	local ring = mk(Vector3.new(0.2, 2, 2), col.Core, Enum.Material.Neon, Enum.PartType.Cylinder)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0, 1)) * CFrame.Angles(0, math.rad(90), 0)
	ring.Transparency = 0.2
	ring.Parent = self.folder
	TweenService:Create(ring, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, big and 12 or 8, big and 12 or 8), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.3)
	local fx = self.ctx.fx
	fx:play("pop", 0.9 + math.random() * 0.25 + (big and -0.2 or 0), big and 0.8 or 0.6)
	local coins = tonumber(info.coins) or 0
	if coins <= 0 then
		return
	end
	-- コインが ぽんっと とびだす（3D）
	local mine = info.by == Players.LocalPlayer.UserId
	local shown = math.min(coins, 6)
	for k = 1, shown do
		local p = mk(Vector3.new(0.22, 1.3, 1.3), GOLD, Enum.Material.Neon, Enum.PartType.Cylinder)
		p.Parent = self.folder
		local a = math.rad(60 + (k - (shown + 1) / 2) * 16 + math.random(-6, 6))
		local sp = 30 + math.random() * 8
		table.insert(self.bits, { p = p, pos = pos + Vector3.new(0, 0.5, 1.2), vel = Vector3.new(math.cos(a) * sp * 0.6, math.sin(a) * sp, 0), g = 120, t0 = os.clock(), life = 0.42, spin = 0, spinSpeed = 18, roll = math.rad(90), size = p.Size })
	end
	-- 少し 上がってから 画面の カウンターへ すいこまれる（チャリン）
	task.delay(0.28, function()
		local ui = self.ctx.ui
		if ui and ui.farmFly then
			ui:farmFly(pos + Vector3.new(0, 4, 1), coins, tonumber(info.total) or 0, mine)
		end
	end)
end

function SlimeFX:clear()
	for src in self.views do
		self:_drop(src)
	end
	for _, b in self.bits do
		b.p:Destroy()
	end
	table.clear(self.bits)
end

return SlimeFX
