--!strict
-- 章の終わりの、短い場面。結果を見終えて「帰る」を押した後に流れ、次の「なぜ」を一つだけ残す（構成は STAGES.md）
local RS, Run, Tween, Players = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("TweenService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Assets, Voice = require(Shared.Config), require(Shared.Stage), require(Shared.Assets), require(Shared.Voice) :: any
local M = C.M
local Hud, Fx, Puppet, Type = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Puppet")) :: any, require(script.Parent:WaitForChild("Type")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local After = { on = false, hide = nil :: (() -> { Instance })? }
local PAPER = Color3.fromRGB(232, 226, 212)
local gui = make("ScreenGui", { Name = "After", ResetOnSpawn = false, DisplayOrder = 7, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
for i = 0, 1 do make("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 8 }, gui) end
local black = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(5, 5, 7), BorderSizePixel = 0, ZIndex = 6 }, gui)
local line = Type.new(gui, { size = px(20), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.80), color = PAPER, z = 12, alpha = 0 })
local skipB = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -px(52), 1, -px(8)), Size = UDim2.fromOffset(px(120), px(38)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 21 }, gui)
Type.new(skipB, { ruby = false, size = px(15), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 22 }):set(Hud.touch and "飛ばす" or "Space　飛ばす")
local cur: any = nil
local run = 0
local function ease(o: any, sec: number, to: any, style: any?) Tween:Create(o, TweenInfo.new(sec, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), to):Play() end

-- 面の剣士。狩人と同じ骨組みの、黒い影。顔だけが白い
local function shade(cf: CFrame): any
	local p = Puppet.new("hero")
	for _, o in p.model:GetDescendants() do
		if o:IsA("SurfaceAppearance") then o:Destroy() elseif o:IsA("BasePart") then o.Color, o.Material, o.Transparency, o.CastShadow = Color3.fromRGB(11, 11, 13), Enum.Material.SmoothPlastic, 1, false end
	end
	p:play("guard")
	p:update(0.3, cf)
	local face = {}
	local function plate(size: Vector3, color: Color3, off: CFrame)
		local o = Fx.spot(cf.Position)
		o.Shape, o.Size, o.Color, o.Transparency, o.Material = Enum.PartType.Ball, Vector3.one, color, 1, Enum.Material.SmoothPlastic
		local m = Instance.new("SpecialMesh"); m.MeshType, m.Scale, m.Parent = Enum.MeshType.Sphere, size, o
		table.insert(face, { o, off })
	end
	plate(Vector3.new(0.50, 0.70, 0.20), Color3.fromRGB(206, 200, 184), CFrame.new(0, 0, 0))
	for i = -1, 1, 2 do plate(Vector3.new(0.12, 0.035, 0.06), Color3.fromRGB(6, 6, 7), CFrame.new(i * 0.115, 0.05, -0.09) * CFrame.Angles(0, 0, i * 0.12)) end
	plate(Vector3.new(0.13, 0.03, 0.05), Color3.fromRGB(70, 18, 16), CFrame.new(0, -0.20, -0.085))
	local s = { p = p, cf = cf, v = 1 }
	function s.fade(v: number)
		s.v = v
		for _, o in p.model:GetDescendants() do if o:IsA("BasePart") then o.Transparency = v end end
		for _, q in face do q[1].Transparency = v end
	end
	function s.step(dt: number)
		p:update(dt * 0.35, s.cf)
		local h = p:at("Head").Position + s.cf.LookVector * 0.36 + Vector3.new(0, 0.22, 0)
		for _, q in face do q[1].CFrame = CFrame.lookAt(h, h + s.cf.LookVector) * CFrame.Angles(-0.10, 0, 0.05) * q[2] end
	end
	function s.done() p:destroy(); for _, q in face do q[1]:Destroy() end end
	return s
end

local S: { [number]: any } = {}
-- 一章：弥助の問い。霧の奥に、面の剣士。まばたきの間に、消える
S[1] = { sec = 21, cam = function(t: number)
	local o = Stage.at(0, 0)
	if t < 9.6 then return o + Vector3.new(-1.6, 1.55, -5.4 + t * 0.10) * M, o + Vector3.new(0.4, 1.5 - t * 0.02, 6) * M, 48 end
	if t < 15.2 then local u = (t - 9.6) / 5.6; return o + Vector3.new(-0.5, 1.45, 3.4 + u * 1.5) * M, o + Vector3.new(0.35, 1.45, 11) * M, 34 - u * 5 end
	return o + Vector3.new(-1.2, 1.7, 1.5 - (t - 15.2) * 0.12) * M, o + Vector3.new(0.5, 1.5, 11) * M, 46
end, open = function(c: any)
	local o = Stage.at(0, 0)
	c.man = shade(CFrame.lookAt(o + Vector3.new(0.35, 0, 11.2) * M, o + Vector3.new(-0.4, 0, 0) * M))
	c.at(0.6, function() for i = 0, 7 do c.at(i * 0.7, function() Fx.motes("ember", o + Vector3.new(math.random(-20, 20) / 10, 0.4, math.random(0, 30) / 10) * M, Vector3.yAxis, 1) end) end end)
	c.at(1.6, function() c.say("yasuke6") end)
	c.at(9.0, function() Fx.sound("bell", nil, 0.45, 0.55) end)
	c.at(9.6, function() Fx.sound("musou", nil, 0.25, 0.5) end)
	c.at(14.9, function() c.blink() end)
	c.at(15.05, function() Fx.papers(c.man.cf.Position + Vector3.new(0, 3, 0), 5); c.gone = true end)
	c.at(16.4, function() c.say("nanashi9") end)
end, frame = function(c: any, dt: number)
	c.man.fade(c.gone and 1 or 1 - 0.94 * math.clamp((c.t - 7.4) / 2.2, 0, 1))
	c.man.step(dt)
end }
-- 二章：鐘の余韻に、沼から歌が返る。鐘には、新しい刀傷
S[2] = { sec = 25, cam = function(t: number)
	local b = Stage.data.pt.bell
	local o = Vector3.new(-b[1], b[3], b[2]) * M
	if t < 11 then local u = t / 11; return o + Vector3.new(3.2 - u * 0.8, 0.1, 3.6 - u * 1.2) * M, o + Vector3.new(0, 0.75, 0) * M, 42 - u * 6 end
	if t < 16.5 then local u = (t - 11) / 5.5; return o + Vector3.new(0.92, 0.95, 1.55 - u * 0.25) * M, o + Vector3.new(0.18, 0.86 - u * 0.1, 0.3) * M, 40 end
	local u = (t - 16.5) / 8.5; return o + Vector3.new(4.5 + u, 0.6 + u * 0.5, 4.0) * M, o + Vector3.new(30, 2.4 + u, 30) * M, 48
end, open = function(c: any)
	local b = Stage.data.pt.bell
	local o = Vector3.new(-b[1], b[3], b[2]) * M
	c.cut = {}
	for i, q in { { 0.040, 0.012, Color3.fromRGB(14, 16, 15) }, { 0.013, 0.017, Color3.fromRGB(214, 190, 142) } } do -- 青錆の下から、地金が光る
		for k = -5, 5 do -- 鐘の丸みに沿って、短い傷をつなぐ。両端は細く
			local z, thin = 0.79 + k * 0.021, math.sqrt(1 - (math.abs(k) / 5.6) ^ 2)
			local a, r = 0.44 + k * 0.135, 0.50 + (z - 0.6) * 0.15
			local out = Vector3.new(math.sin(a), 0, math.cos(a))
			local p = Fx.spot(o)
			p.Shape, p.Transparency, p.Color, p.Material = Enum.PartType.Ball, 0, q[3], i == 2 and Enum.Material.Neon or Enum.Material.SmoothPlastic
			local m = Instance.new("SpecialMesh"); m.MeshType, m.Scale, m.Parent = Enum.MeshType.Sphere, Vector3.new(0.125, q[1] * thin, q[2]) * M, p
			p.Size = Vector3.one
			local at = o + (out * r + Vector3.new(0, z, 0)) * M
			p.CFrame = CFrame.lookAt(at, at + out) * CFrame.Angles(0, 0, -math.atan(0.021 / (0.135 * r)))
			table.insert(c.cut, p)
		end
	end
	c.at(0.5, function() Fx.sound("bell", nil, 0.9, 0.42) end)
	c.at(3.0, function() c.say("nanashi10") end)
	c.at(9.0, function() Fx.sound("bell", nil, 0.4, 0.42) end)
	c.at(11.0, function() Fx.sound("kin", nil, 0.7, 0.6) end)
	c.at(11.6, function() c.text("鐘の肩に、刀傷。……まだ、錆びていない。", 4.4) end)
	c.at(17.2, function() Fx.sound("suzu", nil, 0.5, 0.9); c.say("sayo6") end)
end, shut = function(c: any) for _, p in c.cut do p:Destroy() end end }
-- 三章：小夜の問い。知らない間に、帳面へ、自分の字で一つの名
S[3] = { sec = 24, cam = function(t: number)
	local o = Stage.at(0, 110)
	return o + Vector3.new(-2.4 + t * 0.05, 1.5, -6 + t * 0.12) * M, o + Vector3.new(0.5, 1.2 + t * 0.16, 7) * M, 48
end, open = function(c: any)
	local o = Stage.at(0, 110)
	c.at(0.6, function() for i = 0, 6 do c.at(i * 0.7, function() Fx.motes("ember", o + Vector3.new(math.random(-20, 20) / 10, 0.4, math.random(0, 40) / 10) * M, Vector3.yAxis, 1) end) end end)
	c.at(1.4, function() Fx.sound("suzu", nil, 0.45, 0.8); c.say("sayo7") end)
	c.at(7.4, function() -- 帳面
		ease(black, 0.8, { BackgroundTransparency = 0.04 })
		local H = px(330)
		local f = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(H * 1.78, H), BackgroundTransparency = 1, Image = "rbxassetid://" .. ((Assets.img :: any).bg_note or 0), ImageTransparency = 1, ZIndex = 7 }, gui)
		c.book = f
		ease(f, 0.9, { ImageTransparency = 0 })
		Fx.sound("paper", nil, 0.8, 0.8)
		local ink = Color3.fromRGB(24, 18, 14)
		for i, q in { { "一", "弥助" }, { "二", "円慶" }, { "三", "小夜" } } do
			local y = 0.17 + (i - 1) * 0.17
			Type.new(f, { size = px(13), ink = true, align = 0, pos = UDim2.fromScale(0.54, y + 0.03), color = Color3.fromRGB(84, 64, 48), z = 9, alpha = 0 }):set(q[1]):fade(1, 0.6)
			Type.new(f, { size = px(25), ink = true, ruby = false, align = 0, pos = UDim2.fromScale(0.60, y), color = ink, z = 9, alpha = 0 }):set(q[2]):fade(1, 0.6)
		end
		c.at(3.0, function() Fx.sound("rustle", nil, 0.6, 0.7) end)
		c.at(3.4, function() -- ひとりでに、滲み出す
			local blot = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.665, 0.78), Size = UDim2.fromOffset(px(20), px(20)), ImageColor3 = Color3.fromRGB(16, 12, 11), ImageTransparency = 0.3, ZIndex = 8 }, f)
			ease(blot, 2.6, { Size = UDim2.fromOffset(px(150), px(110)), ImageTransparency = 0.82 })
			Type.new(f, { size = px(13), ink = true, align = 0, pos = UDim2.fromScale(0.54, 0.74), color = Color3.fromRGB(84, 64, 48), z = 9, alpha = 0 }):set("四"):fade(1, 1.4)
			Type.new(f, { size = px(58), font = "b", ink = true, ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.665, 0.77), color = Color3.fromRGB(110, 20, 14), z = 9, alpha = 0 }):set("燈"):fade(1, 2.2)
			Fx.sound("bell", nil, 0.5, 0.45)
		end)
		c.at(7.0, function() c.text("書いた覚えは、ない。……自分の、字だ。", 4.6) end)
	end)
end, shut = function(c: any) if c.book then c.book:Destroy() end end }

local function finish(c: any)
	if cur ~= c then return end
	cur = nil
	run += 1
	line:show(0)
	if c.s.shut then c.s.shut(c) end
	if c.man then c.man.done() end
	for _, h in c.hidden do h[1].Parent = h[2] end
	skipB.Visible = false
	black.BackgroundTransparency = 0
	-- 次の章の名を残して、帰る
	local card = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9 }, gui)
	After.card = card
	local nx = Stage.next[Stage.n]
	Type.new(card, { size = px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.36), color = Color3.fromRGB(158, 152, 140), z = 10, alpha = 0 }):set("つづく"):fade(1, 1.0)
	Type.new(card, { size = px(40), font = "b", ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.48), color = PAPER, z = 10, alpha = 0 }):set(nx[1]):fade(1, 1.2, 0.09)
	Type.new(card, { size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.60), color = Color3.fromRGB(214, 172, 96), z = 10, alpha = 0 }):set(nx[2]):fade(1, 1.6)
	Fx.sound("bell", nil, 0.7, 0.6)
	Fx.wail(0.8)
	local my = run
	task.delay(3.0, function() if run == my then Fx.hush(0.09) end end) -- 言い終わらないうちに、断ち切れる
	task.delay(3.4, function() if run == my and c.done then c.done() end end)
end
function After.skip() if cur and cur.t > 0.6 then finish(cur) end end
skipB.Activated:Connect(function() After.skip() end)
function After.close()
	local c = cur
	if c then c.done = nil; finish(c) end
	run += 1
	if After.card then After.card:Destroy(); After.card = nil end
	gui.Enabled, After.on = false, false
	Hud.gui.Enabled = true
end
function After.play(done: () -> ())
	After.close()
	local s = S[Stage.n]
	if not s then done() return end
	run += 1
	local id = run
	After.on = true
	local c: any = { t = 0, s = s, hidden = {}, done = done, job = {} }
	function c.at(sec: number, f: () -> ()) table.insert(c.job, { c.t + sec, f }) end
	function c.text(w: string, sec: number)
		line:show(0); line:set(w); line:fade(1, 0.5, 0.03)
		c.at(sec, function() line:fade(0, 0.5) end)
	end
	function c.say(k: string) local v = Voice[k]; if Hud.speak then Hud.speak(k) end; c.text(v[1], math.max(2.6, v[2] + 0.4)) end
	function c.blink()
		black.BackgroundTransparency = 0
		task.delay(0.16, function() if cur == c then black.BackgroundTransparency = 1 end end)
	end
	if After.hide then for _, m in After.hide() do table.insert(c.hidden, { m, m.Parent }); m.Parent = nil end end
	line:show(0)
	cur = c
	black.BackgroundTransparency = 0
	gui.Enabled, skipB.Visible, Hud.gui.Enabled = true, true, false
	s.open(c)
	ease(black, 1.4, { BackgroundTransparency = 1 })
	_ = id
end
Run:BindToRenderStep("After", Enum.RenderPriority.Camera.Value + 6, function(dt)
	local c = cur
	if not c then return end
	dt = math.min(dt, 0.1)
	c.t += dt
	for i = #c.job, 1, -1 do local j = c.job[i]; if c.t >= j[1] then table.remove(c.job, i); j[2]() end end
	if cur ~= c then return end
	if c.s.frame then c.s.frame(c, dt) end
	local p, l, fov = c.s.cam(c.t)
	local n = os.clock() * 0.5
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, fov
	cam.CFrame = CFrame.lookAt(p, l) * CFrame.Angles(math.noise(n, 1) * 0.008, math.noise(n, 2) * 0.008, 0)
	if c.t > c.s.sec - 1 and not c.out then c.out = true; ease(black, 0.9, { BackgroundTransparency = 0 }) end
	if c.t >= c.s.sec then finish(c) end
end)
return After
