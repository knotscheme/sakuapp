--!strict
-- 初めて出会う妖怪の短い映像。敵の本体とは別に、その場限りの人形を立てて撮る（図鑑からも同じ物を見直せる）
local RS, Run, Tween, Players = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("TweenService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Yokai = require(Shared.Config), require(Shared.Yokai)
local function crown(p: any): string return p.index.Head and "Head" or p.index.Eye and "Eye" or p.index.Face and "Face" or "Crown" end
local M = C.M
local Hud, Fx, Puppet, Type = require(script.Parent:WaitForChild("Hud")), require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Puppet")), require(script.Parent:WaitForChild("Type"))
local Movie = { on = false, hide = nil :: (() -> { Instance })? }
local make, px, pic = Hud.make, Hud.px, Hud.pic
local gui = make("ScreenGui", { Name = "Movie", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local bars = {}
for i = 0, 1 do bars[i] = make("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui) end
local black = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 20 }, gui)
local skipB = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -px(52), 1, -px(8)), Size = UDim2.fromOffset(px(120), px(38)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 21 }, gui)
Type.new(skipB, { size = px(15), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(232, 226, 212), z = 22 }):set(Hud.touch and "飛ばす" or "Space　飛ばす")
local card: Frame? = nil
local run = 0
local cur: any = nil
-- 縦書きの名。一字ずつ、墨とともに打ち付ける
local function title(q: any, id: number)
	local f = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, gui)
	card = f
	local big = math.floor(workspace.CurrentCamera.ViewportSize.Y * 0.30)
	local n, x = utf8.len(q.name) or 2, 0.77
	if n > 2 then big = math.floor(big * ({ 0.94, 0.72, 0.58 })[math.min(n, 5) - 2]) end -- 長い名は、画面に収まるように詰める
	local i = 0
	for _, c in utf8.codes(q.name) do
		i += 1
		local at = UDim2.new(x, 0, 0.5, math.floor((i - (n + 1) / 2) * big * 1.04))
		local k = i
		task.delay(0.25 + (i - 1) * 0.32, function()
			if run ~= id then return end
			local ink = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(big * 1.7, big * 1.25), Rotation = k * 70, ImageColor3 = Color3.fromRGB(8, 7, 9), ImageTransparency = 1, ZIndex = 5 }, f)
			Tween:Create(ink, TweenInfo.new(0.18), { ImageTransparency = 0.35, Size = UDim2.fromOffset(big * 1.35, big * 1.2) }):Play()
			local t = Type.new(f, { size = big, font = "k", ruby = false, anchor = Vector2.new(0.5, 0.5), pos = at, color = Color3.fromRGB(238, 232, 218), z = 6 }):set(utf8.char(c))
			local s = make("UIScale", { Scale = 2 }, t.f)
			Tween:Create(s, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
			task.delay(0.12, function() if run == id then Fx.sound("stomp", nil, 0.55, 0.9 + k * 0.08); if cur then cur.shake = 1 end end end)
		end)
	end
	local function column(s: string, size: number, dx: number, color: Color3, delay: number) -- 縦の細い列
		local len, j = utf8.len(s) or 1, 0
		for _, c in utf8.codes(s) do
			j += 1
			Type.new(f, { size = size, ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(x, dx, 0.5, math.floor((j - (len + 1) / 2) * size * 1.16)), color = color, alpha = 0, z = 6 }):set(utf8.char(c)):fade(1, 0.5, delay + j * 0.05)
		end
	end
	column(q.yomi, px(17), big * 0.66, Color3.fromRGB(214, 172, 96), 0.9)
	column(q.line, px(17), -big * 0.72, Color3.fromRGB(232, 226, 212), 1.1)
end
local function close()
	local c = cur
	if not c then return end
	cur = nil
	run += 1
	c.p:destroy()
	for _, o in c.lights do o:Destroy() end
	for _, h in c.hidden do h[1].Parent = h[2] end
	if card then (card :: Frame):Destroy(); card = nil end
	gui.Enabled = false
	Hud.gui.Enabled = true
	Movie.on = false
	Hud.film(false)
	black.BackgroundTransparency = 1
	if c.done then c.done(c.skipped) end
end
function Movie.skip()
	if cur and cur.t > 0.3 then cur.skipped = true; close() end
end
skipB.Activated:Connect(Movie.skip)
-- base: 妖怪の立つ所（前 = LookVector）
function Movie.play(kind: string, base: CFrame, done: ((boolean?) -> ())?)
	close()
	local q = Yokai.list[kind]
	if not q or not q.shots then if done then done(true) end return end -- 図鑑にまだ無い妖怪
	run += 1
	Movie.on = true
	Hud.film(true)
	Hud.gui.Enabled = false
	gui.Enabled = true
	local hidden = {}
	if Movie.hide then for _, m in Movie.hide() do table.insert(hidden, { m, m.Parent }); m.Parent = nil end end
	local p = Puppet.new(kind)
	p:play("idle")
	p:update(0, base)
	local head = p:at(crown(p)).Position.Y
	local H = math.max(0.95 * M, head - base.Position.Y)
	local lights = {}
	for _, l in { { 1.6, 1.6, 2.2, Color3.fromRGB(255, 214, 170), 1.7 }, { -1.8, 1.9, -1.4, Color3.fromRGB(140, 190, 230), 3 }, { -1.6, 0.5, 1.8, Color3.fromRGB(150, 180, 190), 0.8 } } do -- 主の灯り、後ろの縁、影の起こし
		local s = Fx.spot(base * Vector3.new(l[1] * H, l[2] * H, -l[3] * H))
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = l[4], 6 * H, l[5], false, s
		table.insert(lights, s)
	end
	cur = { q = q, p = p, base = base, H = H, i = 0, e = 0, t = 0, shake = 0, lights = lights, hidden = hidden, done = done, id = run }
	black.BackgroundTransparency = 0
end
Run:BindToRenderStep("Movie", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local c = cur
	if not c then return end
	dt = math.min(dt, 0.1)
	c.t += dt
	c.e += dt
	local s = c.q.shots[c.i]
	if not s or c.e >= s.sec then
		c.i += 1
		c.e = 0
		s = c.q.shots[c.i]
		if not s then close() return end
		c.p:play(s.clip, { restart = true, fade = 0, speed = 1 })
		c.look = nil
		if s.sound then Fx.sound(s.sound, c.base.Position + Vector3.new(0, 3, 0), s.vol or 0.8) end
		if s.voice then task.delay(0.35, function() if cur == c then Fx.sound(((C.size :: any)[c.p.who] and s.name and "roar_" or "v_") .. c.p.who, c.base.Position + Vector3.new(0, 3, 0), 0.9) end end) end
		if s.name then title(c.q, c.id) end
	end
	local u = math.clamp(c.e / s.sec, 0, 1)
	if s.stop then c.p.speed = math.max(0.06, 1 - math.clamp((c.p.time - s.stop + 0.12) / 0.12, 0, 1)) end -- 決めの姿で、ほぼ止まる
	local go = (s.go or 0) * (s.was and 1 or u) - (s.back or 0) * (1 - u)
	local root = c.base * CFrame.new(0, 0, -go * M)
	c.p:update(dt, root)
	local a = Vector3.new(s.from[1], s.from[2], s.from[3]):Lerp(Vector3.new(s.to[1], s.to[2], s.to[3]), u * (2 - u))
	local pos = c.base * Vector3.new(a.X * c.H, a.Y * c.H, -a.Z * c.H - (s.go or 0) * M)
	if pos.Y < c.base.Position.Y + 0.5 then pos = Vector3.new(pos.X, c.base.Position.Y + 0.5, pos.Z) end
	local bone = s.look or crown(c.p)
	local aim = c.p:at(bone).Position
	if s.name then aim = aim:Lerp(c.p:at("Hips").Position, 0.45) end
	c.look = c.look and (c.look :: Vector3):Lerp(aim, 1 - math.exp(-dt * 6)) or aim
	c.shake *= math.exp(-dt * 9)
	local k, n = c.shake * 0.02, os.clock() * 34
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = s.fov or 46
	cam.CFrame = CFrame.lookAt(pos, c.look) * CFrame.Angles(math.noise(n, 1) * k, -math.rad(s.turn or 0) + math.noise(n, 2) * k, 0)
	local last = c.i == #c.q.shots
	black.BackgroundTransparency = math.min(math.clamp(c.t / 0.5, 0, 1), last and math.clamp((s.sec - c.e) / 0.35, 0, 1) or 1)
	local ch = Players.LocalPlayer.Character
	local h = ch and ch:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = 0 end
end)
return Movie
