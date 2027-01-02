--!strict
-- 章の終わりの、短い場面。結果を見終えて「帰る」を押した後に流れ、次の「なぜ」を一つだけ残す（構成は STAGES.md）
local RS, Run, Tween, Players = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("TweenService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Assets, Voice = require(Shared.Config), require(Shared.Stage), require(Shared.Assets), require(Shared.Voice) :: any
local M = C.M
local Hud, Fx, Puppet, Type = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Puppet")) :: any, require(script.Parent:WaitForChild("Type")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local After = { on = false, hide = nil :: (() -> { Instance })?, flat = false }
local PAPER = Color3.fromRGB(232, 226, 212)
local gui = make("ScreenGui", { Name = "After", ResetOnSpawn = false, DisplayOrder = 7, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local bars = {}
for i = 0, 1 do bars[i + 1] = make("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 8 }, gui) end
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
S[1] = { sec = 29, cam = function(t: number)
	local o = Stage.at(0, 0)
	if t < 9.6 then return o + Vector3.new(-1.6, 1.55, -5.4 + t * 0.10) * M, o + Vector3.new(0.4, 1.5 - t * 0.02, 6) * M, 48 end
	if t < 15.2 then local u = (t - 9.6) / 5.6; return o + Vector3.new(-0.5, 1.45, 3.4 + u * 1.5) * M, o + Vector3.new(0.35, 1.45, 11) * M, 34 - u * 5 end
	local u = math.clamp((t - 19.6) / 6, 0, 1); u = u * u * (3 - 2 * u) -- 鐘の音に、顔を上げる
	return o + Vector3.new(-1.2, 1.7, 1.5 - (t - 15.2) * 0.12) * M, o + Vector3.new(0.5 + u * 2.5, 1.5 + u * 5.5, 11) * M, 46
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
	c.at(19.8, function() Fx.sound("bell", nil, 0.75, 0.42) end) -- 二章の鐘と、同じ音
	c.at(20.8, function() c.text("山の方で、鐘が、一つ。", 3.0) end)
	c.at(24.4, function() c.text("……あの寺に、鐘は、もう無いはずだ。", 4.0) end)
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
S[3] = { sec = 33, cam = function(t: number)
	local o = Stage.at(0, 110)
	if t > 20 then local u = math.clamp((t - 22.4) / 7, 0, 1); u = u * u * (3 - 2 * u); return o + Vector3.new(-0.62 - u * 0.5, 0.62 + u * 0.3, -1.5 - u * 0.9) * M, o + Vector3.new(u * 0.5, 0.18 + u * 2.3, u * 2.0) * M, 40 + u * 8 end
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
	-- 帳面を閉じると、足元に、小夜の鈴。紐は絹で、穴の外へ伸びている
	c.silk = {}
	local function bit(shape: any, size: Vector3, color: Color3, mat: any, cf: CFrame): any
		local p = Fx.spot(cf.Position)
		p.Shape, p.Size, p.Color, p.Material, p.Transparency, p.CFrame = shape, size, color, mat, 1, cf
		table.insert(c.silk, p)
		return p
	end
	local base = o + Vector3.new(0, 0.085, 0) * M
	c.suzu = { bit(Enum.PartType.Ball, Vector3.one * 0.16 * M, Color3.fromRGB(176, 128, 52), Enum.Material.Metal, CFrame.new(base)), bit(Enum.PartType.Cylinder, Vector3.new(0.018, 0.168, 0.168) * M, Color3.fromRGB(120, 82, 30), Enum.Material.Metal, CFrame.new(base) * CFrame.Angles(0, 0, math.pi / 2)) }
	c.thread = {}
	local function way(u: number): Vector3 -- 床を少し這ってから、ゆるく弧を描いて昇る
		return base + Vector3.new(0.9 * math.sin(u * 2.6) * u, 0.07 - 0.13 * math.sin(math.min(1, u * 5) * math.pi) * 0.5 + 6.5 * u ^ 2.2, 5.5 * u) * M
	end
	for i = 1, 60 do
		local a, b = way((i - 1) / 60), way(i / 60)
		c.thread[i] = bit(Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude * 1.06, 0.011 * M, 0.011 * M), Color3.fromRGB(236, 228, 212), Enum.Material.Neon, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	end
	c.at(19.4, function() c.book.ImageTransparency = 0; ease(c.book, 0.8, { ImageTransparency = 1 }); for _, l in c.book:GetChildren() do l.Visible = false end end)
	c.at(20.2, function() for _, p in c.suzu do p.Transparency = 0 end; ease(black, 1.0, { BackgroundTransparency = 1 }); Fx.sound("suzu", nil, 0.6, 0.8) end)
	c.at(21.4, function() c.text("小夜の、鈴。……紐は、絹だ。", 3.6) end)
	for i, p in c.thread do c.at(21.8 + i * 0.09, function() ease(p, 0.4, { Transparency = 0.12 }) end) end
	c.at(26.4, function() Fx.sound("suzu", nil, 0.35, 0.6); c.text("糸は、穴の外へ、続いている。……蚕の谷の、方へ。", 5.0) end)
end, shut = function(c: any) if c.book then c.book:Destroy() end; for _, p in c.silk do p:Destroy() end end }

-- 昔の姿。名を寄せる前に、その場所に立って、語る。c.cast(人, x, y, 向く先 x, y) で立たせる
local function at(b: number, x: number, y: number, z: number): Vector3 return Vector3.new(-x, b + z, y) * M end
local function view(b: number, p: { number }, l: { number }, q: { number }?, u: number?): (Vector3, Vector3)
	local a, t = at(b, p[1], p[2], p[3]), at(b, l[1], l[2], l[3])
	if q then a = a:Lerp(at(b, q[1], q[2], q[3]), u or 0) end
	return a, t
end
local ROOF = 0 -- 屋上の床の高さ
local HALL, WELL = 16.21, -2.6 -- 本堂の畳と、井戸のまわりの地面の高さ
S[12] = { sec = 33.4, stay = true, base = HALL, cam = function(t: number)
	local p, l
	if t < 4.6 then p, l = view(HALL, { -20.6, -44.9, 1.35 }, { -29, -43.8, 1.0 }, { -21.7, -44.8, 1.35 }, t / 4.6); return p, l, 46 end
	if t < 10.9 then p, l = view(HALL, { -23.7, -45.1, 1.46 }, { -26.2, -43.9, 1.22 }, { -24.1, -44.95, 1.44 }, (t - 4.6) / 6.3); return p, l, 38 end
	if t < 17.6 then p, l = view(HALL, { -24.85, -42.85, 1.10 }, { -26.2, -44.1, 1.38 }, { -25.05, -43.05, 1.14 }, (t - 10.9) / 6.7); return p, l, 36 end
	if t < 24.9 then p, l = view(HALL, { -28.4, -45.6, 2.0 }, { -23.8, -43.9, 0.85 }, { -27.4, -45.1, 1.7 }, (t - 17.6) / 7.3); return p, l, 44 end
	p, l = view(HALL, { -26.2, -42.3, 1.1 }, { -24.75, -44, 1.05 }, { -25.9, -42.6, 0.95 }, (t - 24.9) / 8.5)
	return p, l, 42
end, open = function(c: any)
	c.cast("enkei", -26.2, -44, -30, -44)
	c.at(0.3, function() Fx.sound("bell", nil, 0.45, 0.5) end)
	c.at(4.6, function() c.turn("enkei", -20, -44.6, "talk") end)
	c.at(5.0, function() c.say("enkei4") end)
	c.at(10.9, function() c.pose("enkei", "look") end)
	c.at(11.2, function() c.say("enkei5") end)
	c.at(16.5, function() c.leave("enkei") end)
	c.at(17.4, function() c.cast("ryonen", -24.6, -44, -30, -44) end)
	c.at(18.0, function() c.say("ryonen1") end)
	c.at(24.9, function() c.pose("ryonen", "bow", 0.62); c.say("ryonen2") end)
	c.at(31.4, function() c.leave("ryonen") end)
end }
S[13] = { sec = 25.2, stay = true, base = WELL, cam = function(t: number)
	local p, l
	if t < 4.0 then p, l = view(WELL, { -4.2, -22.6, 1.7 }, { 1.4, -15.8, 1.0 }, { -3.3, -21.8, 1.6 }, t / 4); return p, l, 46 end
	if t < 9.8 then p, l = view(WELL, { 0.25, -19.5, 1.42 }, { 1.7, -17.3, 1.2 }, { 0.5, -19.15, 1.38 }, (t - 4) / 5.8); return p, l, 40 end
	if t < 17.6 then p, l = view(WELL, { 3.3, -18.9, 1.15 }, { 1.75, -17.35, 1.25 }, { 3.1, -18.65, 1.18 }, (t - 9.8) / 7.8); return p, l, 34 end
	if t < 20.2 then p, l = view(WELL, { 0.5, -21.8, 0.7 }, { -1.5, -16.6, 0.75 }, { 0.2, -21.2, 0.7 }, (t - 17.6) / 2.6); return p, l, 46 end
	p, l = view(WELL, { -0.95, -19.1, 0.86 }, { -1.85, -17.25, 0.84 }, { -1.1, -18.8, 0.86 }, (t - 20.2) / 5)
	return p, l, 36
end, open = function(c: any)
	c.cast("otaki", 1.75, -17.4, -0.4, -15.4)
	c.at(0.4, function() Fx.sound("rustle", nil, 0.7, 0.7) end)
	c.at(4.0, function() c.turn("otaki", 0.2, -19.8, "talk") end)
	c.at(4.3, function() c.say("otaki1") end)
	c.at(9.8, function() c.turn("otaki", 1.4, -19, "look") end)
	c.at(10.1, function() c.say("otaki2") end)
	c.at(16.6, function() c.leave("otaki") end)
	c.at(17.5, function() Fx.sound("suzu", nil, 0.5, 0.9); c.cast("sayo", -1.9, -17.2, -1.3, -19.2) end)
	c.at(20.2, function() c.pose("sayo", "look"); c.say("sayo5") end)
	c.at(23.9, function() c.leave("sayo") end)
end }

-- 四章：窓の下の机。夜が明ける前に、一度書いた名の上へ、自分の名を重ねる
S[14] = { sec = 32.5, stay = true, base = 0, cam = function(t: number)
	local p, l
	if t < 4.4 then p, l = view(0, { 0.2, 78.2, 1.75 }, { 2.9, 82.2, 0.9 }, { 0.9, 78.9, 1.65 }, t / 4.4); return p, l, 48 end
	if t < 12.0 then p, l = view(0, { 4.35, 82.75, 1.12 }, { 2.75, 81.1, 1.22 }, { 4.15, 82.55, 1.14 }, (t - 4.4) / 7.6); return p, l, 38 end
	if t < 16.6 then p, l = view(0, { 2.35, 81.35, 1.30 }, { 3.1, 82.4, 0.42 }, { 2.6, 81.65, 1.02 }, (t - 12) / 4.6); return p, l, 44 end
	if t < 23.0 then p, l = view(0, { 1.75, 82.3, 1.02 }, { 2.95, 81.15, 1.24 }, { 1.9, 82.15, 1.06 }, (t - 16.6) / 6.4); return p, l, 40 end
	p, l = view(0, { 3.9, 83.2, 1.5 }, { 0.2, 80.2, 1.05 }, { 4.1, 83.4, 1.55 }, (t - 23) / 9.5)
	return p, l, 42
end, open = function(c: any)
	c.at(0.4, function() Fx.sound("rustle", nil, 0.6, 0.7) end)
	c.at(0.6, function() c.cast("okinu", 2.85, 81.2, 3.05, 82.6) end)
	c.at(4.8, function() c.say("okinu4") end)
	c.at(12.4, function() Fx.sound("paper", nil, 0.5, 0.8) end)
	c.at(14.0, function() Fx.sound("bell", nil, 0.3, 1.3) end)
	c.at(16.4, function() c.say("okinu5") end)
	c.at(23.0, function() c.turn("okinu", -2.2, 79.4, "idle") end) -- 三つ目の機を、振り返る
	c.at(23.6, function() c.say("okinu7") end)
	c.at(31.0, function() c.leave("okinu") end)
end }
-- 四章の終わり：ほどけた繭の前。反物の端に、三十一の灯り
S[4] = { sec = 33, cam = function(t: number)
	local o = Stage.at(0, 150)
	return o + Vector3.new(-3.0 + t * 0.06, 1.6, -7 + t * 0.10) * M, o + Vector3.new(0.4, 1.4 + t * 0.06, 8) * M, 48
end, open = function(c: any)
	local o = Stage.at(0, 150)
	c.at(0.6, function() for i = 0, 6 do c.at(i * 0.7, function() Fx.motes("ember", o + Vector3.new(math.random(-20, 20) / 10, 0.4, math.random(0, 40) / 10) * M, Vector3.yAxis, 1) end) end end)
	c.at(1.2, function() Fx.sound("rustle", nil, 0.5, 0.8); c.text("ほどけた糸の中に、反物の、続きがあった。", 4.6) end)
	c.at(6.4, function()
		ease(black, 0.8, { BackgroundTransparency = 0.04 })
		local H = px(300)
		local f = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, px(60), 0.44, 0), Size = UDim2.fromOffset(H * 16 / 9, H), BackgroundTransparency = 1, Image = "rbxassetid://" .. ((Assets.img :: any).bg_tan or 0), ImageTransparency = 1, ZIndex = 7 }, gui)
		c.book = f
		ease(f, 1.6, { ImageTransparency = 0 })
		Tween:Create(f, TweenInfo.new(17, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, -px(60), 0.44, 0) }):Play()
		Fx.sound("paper", nil, 0.7, 0.7)
	end)
	c.at(8.2, function() c.say("okinu8") end)
	c.at(15.6, function() Fx.sound("bell", nil, 0.5, 0.45); c.say("nanashi14") end)
	c.at(20.4, function() c.text("布は、名無しが里で目を覚ますより、ずっと前に、織られている。", 4.4) end)
	c.at(25.2, function() -- 反物の端に、小さな札
		local f = c.book
		if not f then return end
		Fx.sound("paper", nil, 0.7, 0.9)
		local W, H = px(74), px(150)
		local t = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, px(60), 0.30, -px(14)), Size = UDim2.fromOffset(W, H), Rotation = 7, BackgroundColor3 = Color3.fromRGB(214, 198, 162), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9 }, f)
		local edge = make("UIStroke", { Color = Color3.fromRGB(74, 50, 34), Thickness = 1.5, Transparency = 1 }, t)
		make("UIGradient", { Rotation = 80, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 176, 146)) }, t)
		local bead = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromOffset(px(9), px(9)), ImageColor3 = Color3.fromRGB(120, 26, 20), ImageTransparency = 1, ZIndex = 10 }, t) -- 縫い留めた、赤い糸
		ease(t, 0.8, { BackgroundTransparency = 0, Rotation = 3, Position = UDim2.new(0.5, px(60), 0.30, 0) })
		ease(edge, 0.8, { Transparency = 0.2 }); ease(bead, 0.8, { ImageTransparency = 0 })
		for i, w in { string.match("花街の揚屋", "^(...)(...)...(...)(...)$") } do
			Type.new(t, { size = px(i < 3 and 30 or 22), font = "b", ink = true, ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, ({ 0.25, 0.47, 0.69, 0.86 })[i]), color = i < 3 and Color3.fromRGB(110, 20, 14) or Color3.fromRGB(28, 20, 16), z = 11, alpha = 0 }):set(w):fade(1, 1.0)
		end
	end)
	c.at(26.6, function() c.text("端に、札が、縫い付けてある。……花街の、揚屋。", 5.4) end)
end, shut = function(c: any) if c.book then c.book:Destroy() end end }

-- 五章：雪の中庭。迎えを待ちながら、三味線を弾いていた冬
S[15] = { sec = 27, stay = true, base = 0, cam = function(t: number)
	local p, l
	if t < 6.2 then p, l = view(0, { -4.6, 99, 3.4 }, { 0, 112, 1.6 }, { -3.2, 102, 2.5 }, t / 6.2); return p, l, 48 end
	if t < 14.0 then p, l = view(0, { 1.75, 108.9, 1.25 }, { 0, 111.4, 1.12 }, { 1.45, 109.2, 1.22 }, (t - 6.2) / 7.8); return p, l, 38 end
	if t < 21.2 then p, l = view(0, { -1.7, 109.6, 1.45 }, { 0.05, 111.35, 1.18 }, { -1.5, 109.8, 1.42 }, (t - 14) / 7.2); return p, l, 34 end
	p, l = view(0, { 0.9, 114.8, 2.2 }, { 0, 100, 0.7 }, { 1.2, 116.2, 2.7 }, (t - 21.2) / 5.8)
	return p, l, 46
end, open = function(c: any)
	local host = Fx.spot(at(0, 0, 108, 10), 27)
	c.snow = Fx.snow(host, Vector3.new(26, 0.4, 26) * M, 90)
	c.at(0.2, function() c.cast("shino", 0, 111.4, 0, 100) end)
	for i, k in { 1, 2, 1, 3, 2, 1, 1, 2, 3 } do c.at(0.6 + i * 0.86 + (i % 3) * 0.18, function() Fx.sound("sham" .. k, nil, 0.32, 0.97) end) end
	c.at(2.2, function() c.say("shino12") end)
	c.at(7.0, function() c.pose("shino", "talk"); c.say("shino13") end)
	c.at(14.4, function() c.turn("shino", -3, 104, "look") end) -- 廊下を通る者が、目を伏せて、過ぎる
	for i = 0, 5 do c.at(14.6 + i * 0.5, function() Fx.sound("step_wood", nil, 0.34 - i * 0.05, 0.9) end) end
	c.at(16.0, function() c.say("shino14") end)
	c.at(21.4, function() c.turn("shino", 0, 100, "idle"); Fx.sound("sham3", nil, 0.4, 0.92) end)
	c.at(25.8, function() c.leave("shino") end)
end, shut = function(c: any) if c.snow then c.snow.Rate = 0 end end }
-- 五章の終わり：大門。番頭が、知っている客にするように、頭を下げる
S[5] = { sec = 33, base = 0, cam = function(t: number)
	local p, l
	if t < 7.4 then p, l = view(0, { -2.6, -186.5, 1.7 }, { 0.6, -203, 1.9 }, { -2.1, -189.5, 1.62 }, t / 7.4); return p, l, 48 end
	if t < 14.6 then p, l = view(0, { -0.75, -194.9, 1.52 }, { 1.05, -197.0, 1.34 }, { -0.5, -195.1, 1.5 }, (t - 7.4) / 7.2); return p, l, 38 end
	p, l = view(0, { 1.9, -198.6, 1.55 }, { -0.7, -194.6, 1.42 }, { 2.3, -199.2, 1.62 }, (t - 14.6) / 7.4)
	return p, l, 42
end, open = function(c: any)
	c.at(0.1, function() c.cast("hero", -0.6, -193.4, 1.0, -197); c.cast("banto", 1.05, -197.0, -0.6, -193.4); local a = c.folk.hero; if a then a.p:play("idle", { fade = 0 }) end end)
	c.at(1.2, function() c.text("雪は、やんでいた。大門の下に、一人だけ、人がいる。", 4.6) end)
	c.at(5.6, function() c.pose("banto", "bow", 0.9); Fx.sound("rustle", nil, 0.4, 0.8) end)
	c.at(6.6, function() c.say("banto1") end)
	c.at(9.4, function() c.pose("banto", "talk"); c.say("banto2") end)
	c.at(14.8, function() c.say("nanashi19") end)
	c.at(16.6, function() Fx.sound("bell", nil, 0.45, 0.45); c.text("この街に、来た覚えは、ない。……連れの、覚えも。", 4.8) end)
	c.at(21.8, function() -- 帰り道：霧の向こうに、里の灯り
		ease(black, 1.0, { BackgroundTransparency = 0 })
		c.at(1.0, function()
			local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, gui)
			c.town = f
			local g = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.04, 1.04), BackgroundTransparency = 1, Image = "rbxassetid://" .. ((Assets.img :: any).bg_sato or 0), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, ZIndex = 7 }, f)
			ease(g, 1.8, { ImageTransparency = 0 })
			Tween:Create(g, TweenInfo.new(11, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1.16, 1.16) }):Play() -- 門へ、歩いて近づく
			c.at(7.6, function() ease(g, 1.4, { ImageColor3 = Color3.fromRGB(150, 150, 160) }) end)
		end)
	end)
	c.at(23.6, function() c.text("帰り道。里の灯りが、見えてきた。", 3.6) end)
	for i = 0, 4 do c.at(23.4 + i * 0.62, function() Fx.sound("step_dirt", nil, 0.3, 0.9) end) end -- 足音が、止まる
	c.at(28.0, function() c.text("……声が、一つも、しない。", 4.0) end)
end, shut = function(c: any) if c.town then c.town:Destroy() end end }

-- 六章の終わり：朝の里。団子と、落ちない墨。綴が、知っていたと認める
S[6] = { sec = 37, base = 0, cam = function(t: number)
	local p, l
	if t < 7.6 then p, l = view(0, { 1.2, -217.4, 2.0 }, { 6.0, -210.4, 1.35 }, { 1.9, -215.8, 1.75 }, t / 7.6); return p, l, 50 end
	if t < 14.4 then p, l = view(0, { 3.75, -212.15, 1.66 }, { 5.3, -210.45, 1.36 }, { 3.95, -212.0, 1.6 }, (t - 7.6) / 6.8); return p, l, 38 end
	if t < 22.6 then p, l = view(0, { -1.55, -209.6, 1.62 }, { -2.0, -206.3, 1.5 }, { -1.65, -208.9, 1.6 }, (t - 14.4) / 8.2); return p, l, 38 end
	if t < 30 then p, l = view(0, { -2.65, -204.75, 1.66 }, { -0.4, -209.1, 1.45 }, { -2.55, -205.1, 1.64 }, (t - 22.6) / 7.4); return p, l, 40 end
	p, l = view(0, { 0.6, -213.6, 1.5 }, { -1.6, -206.6, 1.5 }, { 1.4, -217.0, 2.1 }, (t - 30) / 7)
	return p, l, 46
end, open = function(c: any)
	-- 夜の姿を、朝へ戻す。布の垂れた通りも、名の無い家も、もう無い
	local L = game:GetService("Lighting")
	local air = L:FindFirstChildOfClass("Atmosphere") :: any
	L.ClockTime, L.Brightness, L.Ambient, L.OutdoorAmbient = 6.7, 2.4, Color3.fromRGB(112, 106, 102), Color3.fromRGB(176, 166, 156)
	if air then air.Color, air.Decay, air.Density = Color3.fromRGB(214, 200, 182), Color3.fromRGB(196, 160, 126), 0.30 end
	local set = workspace:FindFirstChild("Scene") or workspace:FindFirstChild("Map")
	for _, o in set and set:GetChildren() or {} do
		if o:IsA("BasePart") and o.Position.Z < -165 * M then
			local n = string.sub(o.Name, 1, 4)
			if n == "Tare" or string.sub(n, 1, 3) == "Ie6" then o.Transparency = 1 end
			if string.find(o.Name, "Glow") then o.Material, o.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(206, 188, 156) end
		end
	end
	c.at(0.1, function()
		c.cast("hatsu", 5.4, -210.3, 3.2, -211.9); c.cast("hero", 3.2, -211.9, 5.4, -210.3)
		local a = c.folk.hero; if a then a.p:play("idle", { fade = 0 }) end
	end)
	for i = 0, 3 do c.at(0.4 + i * 1.7, function() Fx.sound("furin", nil, 0.10, 1.2 + i * 0.1) end) end
	c.at(1.0, function() c.text("目が覚めると、朝だった。里には、声が、戻っていた。", 3.4) end)
	c.at(4.6, function() c.pose("hatsu", "talk"); c.say("hatsu1") end)
	c.at(8.2, function() c.pose("hatsu", "talk"); c.say("hatsu2") end)
	c.at(11.4, function() Fx.sound("suzu", nil, 0.35, 0.9); c.text("手の墨は、落ちない。懐に、鈴の付いた、赤い組紐がある。", 3.0) end)
	c.at(14.3, function() c.leave("hatsu"); c.leave("hero") end)
	c.at(14.5, function() c.cast("tsuzuri", -2.0, -206.3, -0.4, -209.1); c.cast("hero", -0.4, -209.1, -2.0, -206.3) end)
	c.at(15.2, function() c.pose("tsuzuri", "talk"); c.say("tsuzuri1") end)
	c.at(19.0, function() c.say("tsuzuri2") end)
	c.at(23.0, function() c.say("tsuzuri3") end)
	c.at(26.8, function() c.say("nanashi24") end)
	c.at(30.4, function() c.pose("tsuzuri", "idle"); c.text("綴は、帳面を閉じた。……その帳面の字が、半分、自分の字に見えた。", 5.4) end)
end }
-- 灘吉の昔の姿：灯台の最後の夜。返らない合図を待つうちに、迎えが来る。くじを、責めずに出ていく
S[17] = { sec = 45.5, stay = true, base = 11, cam = function(t: number)
	local p, l
	if t < 8.6 then p, l = view(11, { 2.5, 169.5, 1.95 }, { -0.1, 171.6, 1.2 }, { 2.05, 169.2, 1.8 }, t / 8.6); return p, l, 52 end
	if t < 18.0 then p, l = view(11, { 1.55, 171.6, 1.62 }, { 0.2, 170.5, 1.24 }, { 1.4, 171.5, 1.58 }, (t - 8.6) / 9.4); return p, l, 40 end
	if t < 31.4 then p, l = view(11, { 1.95, 171.9, 1.66 }, { 0.25, 170.45, 1.22 }, { 1.75, 171.8, 1.6 }, (t - 18) / 13.4); return p, l, 40 end
	p, l = view(11, { -1.6, 168.6, 1.75 }, { 0.3, 171.4, 1.2 }, { -2.0, 168.3, 1.95 }, (t - 31.4) / 14.1)
	return p, l, 50
end, open = function(c: any)
	local o = Fx.spot(at(11, 0, 172, 1.4)) -- 合図のたびに、強くなる灯
	c.lamp, c.flash = Instance.new("PointLight"), 0
	c.lamp.Color, c.lamp.Range, c.lamp.Brightness, c.lamp.Shadows, c.lamp.Parent = Color3.fromRGB(255, 206, 138), 7 * M, 1, false, o
	c.host = o
	local function beat(sec: number) c.flash = sec; Fx.sound("stamp", nil, 0.6, sec < 0.6 and 1.2 or 0.8) end
	c.at(0.1, function() c.cast("nadakichi", 0.2, 170.5, 0, 172) end)
	c.at(1.0, function() c.say("nada1") end)
	c.at(2.0, function() beat(0.35) end); c.at(3.0, function() beat(1.1) end); c.at(4.7, function() beat(0.35) end)
	c.at(8.8, function() c.turn("nadakichi", 2.4, 170.9, "look"); c.say("nada2") end)
	for i = 0, 5 do c.at(16.4 + i * 0.5, function() Fx.sound("step_wood", nil, 0.16 + i * 0.04, 0.8) end) end -- 下から、大勢の足音
	c.at(19.0, function() c.turn("nadakichi", 1.75, 171.25, "talk"); c.say("nada3") end)
	c.at(25.0, function() c.say("nada4") end)
	c.at(31.8, function() c.turn("nadakichi", 0, 172, "bow"); Fx.sound("rustle", nil, 0.4, 0.8); c.say("nada5") end)
	c.at(39.6, function() c.leave("nadakichi"); Fx.sound("bell", nil, 0.35, 0.5) end)
	c.at(41.0, function() c.text("灯りだけが、残った。", 2.6) end)
end, frame = function(c: any, dt: number)
	c.flash = math.max(0, c.flash - dt)
	c.lamp.Brightness += ((c.flash > 0 and 5 or 1) - c.lamp.Brightness) * math.min(1, dt * 12)
end, shut = function(c: any) if c.host then c.host:Destroy() end end }
-- 七章の終わり：朝の浜。覚えていた者たちは、まだ、目を合わせない。帳面の最後の一行が、切り取られている
S[7] = { sec = 47, base = 0, cam = function(t: number)
	local p, l
	if t < 7.4 then p, l = view(0, { 0.4, -187.4, 2.3 }, { -1.0, -120, 6.0 }, { 0.6, -185.6, 2.05 }, t / 7.4); return p, l, 46 end
	if t < 21.4 then p, l = view(0, { 2.95, -174.7, 1.6 }, { 3.1, -178, 1.42 }, { 3.1, -175.2, 1.56 }, (t - 7.4) / 14); return p, l, 38 end
	if t < 33.0 then p, l = view(0, { 0.5, -177.5, 1.6 }, { 3.2, -177.6, 1.4 }, { 0.85, -177.5, 1.56 }, (t - 21.4) / 11.6); return p, l, 42 end
	p, l = view(0, { 1.0, -174.6, 1.6 }, { 3.0, -178.4, 1.45 }, { -0.6, -170.4, 2.5 }, (t - 33) / 14)
	return p, l, 46
end, open = function(c: any)
	local L = game:GetService("Lighting") -- 夜が明ける
	local air = L:FindFirstChildOfClass("Atmosphere") :: any
	L.ClockTime, L.Brightness, L.Ambient, L.OutdoorAmbient = 6.5, 2.1, Color3.fromRGB(100, 106, 114), Color3.fromRGB(158, 164, 172)
	if air then air.Color, air.Decay, air.Density = Color3.fromRGB(200, 204, 206), Color3.fromRGB(160, 150, 146), 0.32 end
	c.at(0.1, function()
		c.cast("namie", 3.6, -178, 3.0, -150); c.cast("hero", 2.2, -176.6, 3.6, -178)
		local a = c.folk.hero; if a then a.p:play("idle", { fade = 0 }) end
	end)
	for i = 0, 7 do c.at(0.3 + i * 6, function() Fx.sound("water", nil, 0.16, 0.6) end) end
	c.at(1.0, function() c.text("夜が明けた。沖に、船の影は、無い。……波だけが、静かだ。", 5.0) end)
	c.at(7.8, function() c.say("namie3") end)
	c.at(13.6, function() c.say("namie4") end)
	c.at(21.8, function() c.say("nanashi26") end)
	c.at(26.4, function() c.turn("namie", 0, -174, "idle"); c.say("namie5") end)
	c.at(33.6, function() Fx.sound("rustle", nil, 0.4, 0.8); c.text("村の帳面には、差し出された者の名が、消されずに、並んでいた。", 4.4) end)
	c.at(39.0, function() Fx.sound("bell", nil, 0.4, 0.45); c.text("最後の一行だけが、切り取られている。……日付は、今年だった。", 5.6) end)
end }
-- 八章の終わり：もう迷わない廊下の先に、面の剣士。腰の組紐は、枕元の物と、同じ結び方
S[8] = { sec = 45, base = 0, cam = function(t: number)
	local p, l
	if t < 9.4 then p, l = view(0, { 0.5, -147.6, 1.75 }, { 0, -133, 1.2 }, { 0.35, -145.0, 1.62 }, t / 9.4); return p, l, 46 end
	if t < 17.6 then p, l = view(0, { 0.25, -141.4, 1.5 }, { 0, -133.4, 1.3 }, { 0.2, -139.8, 1.46 }, (t - 9.4) / 8.2); return p, l, 34 end
	if t < 25.0 then p, l = view(0, { -0.95, -135.3, 1.05 }, { 0.1, -133.4, 0.98 }, { -0.75, -135.5, 1.0 }, (t - 17.6) / 7.4); return p, l, 34 end
	p, l = view(0, { -1.0, -142.0, 1.55 }, { 0.6, -144.4, 1.38 }, { -1.25, -141.6, 1.6 }, (t - 25) / 20)
	return p, l, 42
end, open = function(c: any)
	local L = game:GetService("Lighting") -- 奥座敷の嵐の青から、廊下の灯りの色へ戻す
	local air = L:FindFirstChildOfClass("Atmosphere") :: any
	L.Ambient, L.OutdoorAmbient = Color3.fromRGB(50, 46, 42), Color3.fromRGB(40, 38, 36)
	if air then air.Color, air.Decay = Color3.fromRGB(120, 110, 98), Color3.fromRGB(56, 48, 42) end
	c.at(0.1, function()
		c.cast("oboro_hito", 0, -133.4, 0, -145)
		if not c.folk.oboro_hito then -- 模型が届くまでは、一章と同じ影
			local a = at(0, 0, -133.4, 0)
			c.kage, c.to = shade(CFrame.lookAt(a, a - Vector3.zAxis)), 0
		end
	end)
	c.at(1.0, function() c.text("四つ角の灯は、もう、傾いていない。", 3.4) end)
	c.at(5.0, function() Fx.sound("suzu1", nil, 0.35, 0.9); c.text("……鈴の音が、ひとつ、した。", 3.2) end)
	c.at(10.0, function() c.text("廊下の端に、白い面の剣士が、立っている。", 3.8) end)
	c.at(14.4, function() c.text("刀に、手をかけてはいない。ただ、澪の消えた方を、見ている。", 3.0) end)
	c.at(14.8, function() c.pose("oboro_hito", "himo") end) -- 左手が組紐に触れ、離すと鈴が揺れる（5.4秒）
	c.at(18.4, function() if c.folk.oboro_hito then Fx.sound("suzu1", nil, 0.4, 0.9) end end)
	c.at(20.1, function() c.pose("oboro_hito", "idle") end)
	c.at(18.0, function() c.text("腰に、赤い組紐。枕元に置かれていた物と、同じ結び方だ。", 4.2) end)
	c.at(22.6, function() c.to = 1; c.leave("oboro_hito"); Fx.sound("rustle", nil, 0.3, 0.7) end)
	c.at(24.8, function() c.cast("yoko", 0.9, -144.8, -0.6, -143.6); for _, o in c.folk.yoko and c.folk.yoko.p.model:GetDescendants() or {} do if o:IsA("BasePart") and (string.find(o.Name, "^M_Weapon") or string.find(o.Name, "^M_Saya")) then o.Transparency = 1 end end; c.cast("hero", -0.2, -145.4, 0.9, -144.8); local a = c.folk.hero; if a then a.p:play("idle", { fade = 0 }) end end)
	c.at(25.6, function() c.say("yoko2") end)
	c.at(31.0, function() c.text("誰に結んでもらったのかは、およう自身も、思い出せない。", 4.4) end)
	c.at(36.0, function() Fx.sound("bell", nil, 0.35, 0.45); c.text("宿を出ると、谷の向こうに、灯ノ里の灯が見えた。……門が、閉まりかけている。", 6.6) end)
end, frame = function(c: any, dt: number)
	local k = c.kage
	if k then k.fade(math.clamp(k.v + math.clamp(c.to - k.v, -dt / 1.2, dt / 1.2), 0, 1)); k.step(dt) end
end, shut = function(c: any) if c.kage then c.kage.done(); c.kage = nil end end }
-- 陽子編一章の終わり：霧の竹林。呼び続ける声から、言葉が一つずつ消える。ほどけた髪を、誰かの手が結び直し（誰の手かは、明かさない）、宿の灯の下へ。八章で見つかる、あの部屋で終わる
S[21] = { sec = 62, base = 0, cam = function(t: number)
	local p, l
	if t < 11 then p, l = view(0, { 1.5, 139.2, 1.5 }, { 0, 136.0, 1.25 }, { 1.1, 138.6, 1.45 }, t / 11); return p, l, 40 end
	if t < 21 then p, l = view(0, { -1.5, 134.2, 1.3 }, { 0.2, 136.6, 1.3 }, { -1.1, 134.8, 1.3 }, (t - 11) / 10); return p, l, 34 end
	if t < 31.4 then p, l = view(0, { -0.02, 137.42, 0.98 }, { -0.09, 136.7, 1.05 }, { 0.02, 137.36, 0.99 }, (t - 21) / 10.4); return p, l, 23 end
	if t < 40 then p, l = view(0, { -0.7, 133.4, 1.15 }, { 0.45, 143, 1.25 }, { -0.5, 134.0, 1.2 }, (t - 31.4) / 8.6); return p, l, 40 end
	if t < 54 then p, l = view(0, { 1.5, 198.9, 1.2 }, { 0.35, 200.7, 1.0 }, { 1.7, 198.6, 1.3 }, (t - 40) / 14); return p, l, 42 end
	p, l = view(0, { 0.4, 139.8, 1.7 }, { 0.2, 136.0, 1.2 }, { 0.8, 144.6, 2.6 }, (t - 54) / 8)
	return p, l, 44
end, open = function(c: any)
	local function yoko(x: number, y: number, fx: number, fy: number)
		if c.folk.yoko then c.folk.yoko.drop(); c.folk.yoko = nil end
		c.cast("yoko", x, y, fx, fy)
	end
	c.at(0.1, function() yoko(0, 136.0, 0, 143) end)
	c.at(0.8, function() c.text("「ねえ。どこ。……返事を、して」", 3.0) end)
	c.at(4.2, function() c.text("「さっきの、白い着物の人。名前を、聞けなかった人」", 3.4) end)
	c.at(8.0, function() c.text("「わたし、ようこ。……聞こえて　る？」", 3.2) end)
	c.at(11.8, function() Fx.sound("splash", nil, 0.3, 0.5); c.text("「ど　　い　の。……へん　を、　て」", 3.2) end)
	c.at(15.6, function() Fx.sound("splash", nil, 0.3, 0.45); c.text("「　　　　……　　　　　ぁ」", 3.0) end)
	c.at(20.7, function() c.blink() end)
	c.at(20.95, function() c.pose("yoko", "fallen"); c.cast("oboro_hito", -0.50, 136.70, 1, 136.70) end)
	c.at(21.4, function() c.text("髪が、ほどけていた。……誰かの手が、そっと、触れた。", 4.2) end)
	c.at(22.2, function() c.pose("oboro_hito", "musubu"); Fx.sound("rustle", nil, 0.3, 0.8) end) -- 7.4秒。4.4秒で締まる
	c.at(26.7, function() Fx.sound("suzu1", nil, 0.45, 0.9) end)
	c.at(27.2, function() c.text("鈴が、ひとつ、鳴った。", 3.0) end)
	c.at(29.6, function() c.leave("oboro_hito") end)
	c.at(31.3, function()
		if c.folk.oboro_hito then c.folk.oboro_hito.drop(); c.folk.oboro_hito = nil end
		local p = Fx.spot(at(0, 0.9, 147, 1.5)) -- 霧の奥の、宿の灯
		local g = Instance.new("PointLight"); g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(255, 170, 90), 16 * M, 0, false, p
		p.Shape, p.Size, p.Material, p.Color, p.Transparency = Enum.PartType.Ball, Vector3.one * 0.26 * M, Enum.Material.Neon, Color3.fromRGB(255, 186, 110), 1
		c.hi = { p, g }
		ease(p, 3, { Transparency = 0.1 }); ease(g, 3, { Brightness = 1.8 })
	end)
	c.at(31.9, function() c.text("顔を上げると、誰も、いなかった。", 3.0) end)
	c.at(35.4, function() c.text("霧の奥に、宿の灯が、ひとつ。", 3.2) end)
	c.at(39.7, function() c.blink() end)
	c.at(39.95, function() yoko(0.1, 200.2, -0.4, 205); c.pose("yoko", "fallen") end)
	c.at(40.8, function() c.text("名札の無い部屋。……ここで、待っていれば、来てくれる。", 4.4) end)
	c.at(45.8, function() c.text("言葉は、みんな、無くなった。声だけが、残った。", 4.0) end)
	c.at(48.0, function() Fx.wail(0.7) end)
	c.at(53.7, function() c.blink() end)
	c.at(53.95, function() if c.folk.yoko then c.folk.yoko.drop(); c.folk.yoko = nil end; if c.hi then c.hi[1].Transparency, c.hi[2].Brightness = 1, 0 end end)
	c.at(54.8, function() Fx.sound("bell", nil, 0.35, 0.45); c.text("霧竹の森で、白い着物の人が、目を覚ます。……一日目の、朝。", 5.6) end)
end, shut = function(c: any) if c.hi then c.hi[1]:Destroy(); c.hi = nil end end }
-- 陽子編二章の終わり：屋上。古い板の裏の名を見て、灯りの無い町と、校庭の隅の鳥居を、柵の内側から見る。見下ろす絵・落ちる絵は作らない
S[23] = { sec = 46, base = ROOF, cam = function(t: number)
	local p, l
	if t < 11 then p, l = view(ROOF, { 1.9, 266.2, 1.5 }, { 0, 262.0, 1.15 }, { 1.4, 265.6, 1.45 }, t / 11); return p, l, 38 end
	if t < 20 then p, l = view(ROOF, { 0.62, 262.95, 1.55 }, { 0.02, 262.1, 1.32 }, { 0.5, 262.9, 1.5 }, (t - 11) / 9); return p, l, 32 end
	if t < 31 then p, l = view(ROOF, { -2.2, 260.4, 1.9 }, { 1.2, 272, 2.3 }, { -1.5, 261.4, 1.95 }, (t - 20) / 11); return p, l, 46 end
	p, l = view(ROOF, { 1.2, 262.0, 1.8 }, { 7.6, 286, 0.6 }, { 3.0, 265.4, 1.9 }, (t - 31) / 15)
	return p, l, 40 - (t - 31) * 0.5
end, open = function(c: any)
	black.BackgroundTransparency = 0
	c.cast("yoko", 0, 262, 0.3, 270); c.pose("yoko", "idle")
	for _, o in workspace:GetDescendants() do if string.sub(o.Name, 1, 7) == "Torii23" and o:IsA("BasePart") then o.Transparency = 0 end end
	c.at(0.4, function() ease(black, 1.6, { BackgroundTransparency = 1 }); Fx.sound("wind_low", nil, 0.3, 0.8) end)
	c.at(2.4, function() c.text("数える声は、もう、しない。", 3.2) end)
	c.at(6.4, function() c.text("板の裏の字を、もう一度、なぞってみる。", 3.6) end)
	c.at(11.6, function() c.text("「陽」。……わたしの、書き方だ。", 3.4) end)
	c.at(15.6, function() c.text("となりの名は、墨の下。……二人で、彫ったのだろうか。", 3.8) end)
	c.at(20.8, function() Fx.sound("wind_low", nil, 0.4, 0.7); c.text("家のほうに、灯りは、無い。", 3.2) end)
	c.at(25.4, function() c.text("「お母さん。……わたし、ここに、いるよ」", 3.8) end)
	c.at(31.6, function() c.text("校庭の隅に、鳥居が、立っている。昼には、無かった。", 4.0) end)
	for j, v in { 1.5, 1.68, 1.89, 1.5, 1.26, 1.12 } do c.at(35.4 + j * 0.66, function() Fx.sound("suzu", nil, 0.16, v) end) end
	c.at(36.6, function() c.text("だれかが、ピアノを、弾いている。", 3.4) end)
	c.at(41.0, function() Fx.sound("bell", nil, 0.3, 0.5); c.text("弾く人のいない、音楽室の、ほうから。", 3.8) end)
end }
-- 陽子編三章の終わり：校舎の奥の廊下。灯りのついた職員室の戸と、鳴りつづける電話。だれもいない
S[24] = { sec = 44, base = 0, cam = function(t: number)
	local p, l
	if t < 12 then p, l = view(0, { -0.9, -129.0, 1.5 }, { 0.4, -142, 1.35 }, { -0.7, -131.4, 1.48 }, t / 12); return p, l, 44 end
	if t < 24 then p, l = view(0, { -1.1, -138.2, 1.45 }, { 2.1, -141.4, 1.5 }, { -0.7, -138.8, 1.45 }, (t - 12) / 12); return p, l, 42 end
	p, l = view(0, { 0.3, -134.6, 1.55 }, { 0.6, -152, 1.25 }, { 0.1, -131.0, 1.6 }, (t - 24) / 20)
	return p, l, 40 + (t - 24) * 0.3
end, open = function(c: any)
	black.BackgroundTransparency = 0
	c.cast("yoko", 0.9, -140.6, 0.3, 90); c.pose("yoko", "idle")
	for _, o in workspace:GetDescendants() do if string.sub(o.Name, 1, 7) == "Akari24" and o:IsA("BasePart") then o.Transparency = 0 end end
	local function rin(v: number) for j = 0, 9 do c.at(v + j * 0.085, function() Fx.sound("suzu", nil, 0.24, 1.7 + (j % 2) * 0.1) end) end end
	c.at(0.4, function() ease(black, 1.6, { BackgroundTransparency = 1 }); Fx.sound("wind_low", nil, 0.2, 0.8) end)
	rin(1.4); rin(4.2); rin(7.0)
	c.at(2.6, function() c.text("だれもいない職員室で、電話が、鳴っている。", 3.8) end)
	c.at(7.6, function() c.text("線は、どこにも、つながっていない。", 3.4) end)
	c.at(12.6, function() c.text("「……もしもし？」", 2.6) end)
	c.at(16.0, function() c.text("遠くで、だれかが、あの唄を、歌っている。", 3.8) end)
	c.at(20.4, function() c.text("女の子の、声だった。", 3.0) end)
	for j, v in { 1.26, 1.68, 1.5, 1.12, 1.0 } do c.at(23.6 + j * 0.8, function() Fx.sound("suzu", nil, 0.14, v) end) end
	c.at(25.0, function() c.text("「……どこに、いるの」", 3.0) end)
	c.at(29.4, function() c.text("町の名を、一つだけ言って、電話は、切れた。", 3.8) end)
	c.at(34.6, function() c.text("外へ、出なくちゃ。……霧の、向こうの町へ。", 3.8) end)
	c.at(39.4, function() Fx.sound("bell", nil, 0.3, 0.5) end)
end }
-- 始まりの前半：石が砕け、霧が寄せる
local function kudaku(c: any)
	local o = at(0, 0, 31.75, 0.66)
	-- 祠の要石：注連縄を掛けた、四角い石
	c.stone = {}
	local function block(size: Vector3, off: Vector3, color: Color3, m: any, rot: CFrame?)
		local p = Fx.spot(o)
		p.Shape, p.Size, p.Color, p.Material, p.Transparency = Enum.PartType.Block, size * M, color, m, 0
		p.CFrame = CFrame.new(o + off * M) * (rot or CFrame.identity)
		table.insert(c.stone, p)
	end
	block(Vector3.new(0.46, 0.62, 0.34), Vector3.new(0, 0.05, 0), Color3.fromRGB(92, 96, 94), Enum.Material.Slate)
	block(Vector3.new(0.40, 0.10, 0.28), Vector3.new(0, 0.40, 0), Color3.fromRGB(84, 88, 86), Enum.Material.Slate)
	block(Vector3.new(0.50, 0.055, 0.38), Vector3.new(0, 0.16, 0), Color3.fromRGB(186, 168, 124), Enum.Material.Fabric)
	for i = -1, 1, 2 do block(Vector3.new(0.07, 0.17, 0.006), Vector3.new(i * 0.12, 0.05, -0.196), Color3.fromRGB(226, 222, 208), Enum.Material.Fabric) end
	c.at(1.0, function() c.say("kata1") end)
	c.at(3.2, function() Fx.sound("kin", nil, 0.5, 0.5) end)
	c.at(4.7, function()
		Fx.sound("slam", nil, 0.8, 0.7); Fx.sound("bell", nil, 0.6, 0.4)
		for _, p in c.stone do p.Transparency = 1 end
		Fx.rocks(o, 9, 0.35)
		Fx.motes("ash", o, Vector3.yAxis, 3)
		c.jolt = c.t
	end)
	c.at(7.0, function() c.say("kata2") end)
	c.at(7.0, function() -- 霧が、通りを呑む
		for i = 0, 5 do
			local p = Fx.spot(at(0, i % 2 * 5 - 2.5, 26 - i * 6, 0.8), 14)
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection = "rbxasset://textures/particles/smoke_main.dds", 1.6, NumberRange.new(4, 6), NumberRange.new(5, 8), Enum.NormalId.Front
			e.Size, e.Transparency = NumberSequence.new(9, 24), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(1, 1) })
			e.Color, e.LightInfluence, e.RotSpeed, e.Rotation = ColorSequence.new(Color3.fromRGB(150, 160, 162)), 0.5, NumberRange.new(-8, 8), NumberRange.new(0, 360)
			e.Parent = p
			task.delay(5, function() e.Enabled = false end)
		end
		Fx.wail(0.5, true)
	end)
end
-- 始まりの後半：祠の前で、燈に見つけられる。o: 何秒早めるか
local function mitsukaru(c: any, o: number)
	c.at(18.6 - o, function() c.cast("hero", 0.1, 28.5, 0, 20); local a = c.folk.hero; if a then a.p:play("fallen", { fade = 0 }) end end)
	for i = 0, 4 do c.at(19.6 - o + i * 0.62, function() Fx.sound("step", nil, 0.14 + i * 0.05, 0.9) end) end -- 近づく足音
	c.at(22.0 - o, function() c.cast("tomori", -0.65, 26.2, 0.1, 28.5) end)
	c.at(22.6 - o, function() c.say("tomori5") end)
	c.at(25.4 - o, function() c.pose("tomori", "talk"); c.say("tomori6") end)
	c.at(28.6 - o, function() c.say("nanashi11") end)
	c.at(32.0 - o, function() c.turn("tomori", -3.4, 25.4, "idle"); c.say("tomori7") end) -- 目をそらす
	c.at(33.9 - o, function() c.turn("tomori", 0.1, 28.5, "talk"); c.say("tomori8") end)
	c.at(37.3 - o, function() c.pose("hero", "idle"); local t_ = c.folk.tomori; if t_ then t_.cf = CFrame.lookAt(at(0, -1.7, 24.2, 0), at(0, -1.2, 10, 0)); t_.p:play("idle") end end)
	c.at(38.4 - o, function() c.say("kata4") end)
end
-- 始まり：石が砕け、霧が里へ寄せ、祠の前で名無しが見つかる。初めての人に一度流れ、書き物からも見返せる
After.START = 20
S[20] = { sec = 45, stay = true, base = 0, start = true, cam = function(t: number)
	local p, l
	if t < 6.8 then p, l = view(0, { 1.3, 27.9, 1.15 }, { 0, 32.0, 0.85 }, { 0.6, 29.6, 1.0 }, t / 6.8); return p, l, 42 end
	if t < 12.2 then local u = (t - 6.8) / 5.4; p, l = view(0, { 0.9, -11, 4.3 }, { 0.1, 14, 1.4 }, { 0.6, -6, 3.3 }, u); return p, l, 50 end
	if t < 19.0 then local u = (t - 12.2) / 6.8; p, l = view(0, { 0.9, -17.6, 1.5 }, { 0, -31, 1.9 }, { 0.5, -19.4, 1.55 }, u); return p, l, 40 end
	if t < 25.2 then local u = (t - 19.0) / 6.2; p, l = view(0, { 1.1, 23.6, 0.55 }, { 0.0, 28.4, 0.85 }, { 0.7, 24.9, 0.7 }, u); return p, l, 40 end
	if t < 31.9 then p, l = view(0, { 0.95, 29.35, 1.35 }, { -0.65, 26.25, 1.42 }, { 0.75, 29.1, 1.36 }, (t - 25.2) / 6.7); return p, l, 36 end
	if t < 37.4 then p, l = view(0, { -1.75, 26.9, 1.3 }, { -0.75, 26.3, 1.40 }, { -1.65, 27.0, 1.32 }, (t - 31.9) / 5.5); return p, l, 40 end
	local u = (t - 37.4) / 7.6
	p, l = view(0, { -0.9, 30.6, 1.6 }, { 0, 10, 1.5 }, { -0.9, 31.4, 1.95 }, u)
	return p, l, 44
end, open = function(c: any) kudaku(c)
	c.man = shade(CFrame.lookAt(at(0, 0.3, -31.5, 0), at(0, 0, -20, 0)))
	c.at(12.8, function() c.say("kata3") end)
	c.at(18.2, function() c.gone = true; Fx.papers(c.man.cf.Position + Vector3.new(0, 3, 0), 4) end)
	mitsukaru(c, 0)
end, frame = function(c: any, dt: number)
	c.man.fade(c.gone and 1 or 1 - 0.95 * math.clamp((c.t - 13.4) / 3.0, 0, 1))
	c.man.step(dt)
end, shut = function(c: any) for _, p in c.stone do p:Destroy() end end }

-- 序章のある時は、始まりの映像を三つに分ける：石が砕ける（里）→ 霧の中で目を覚ます（序章の頭）→ 燈に見つけられる（序章の終わり。里）
After.KUDAKU, After.MEZAME, After.MITSUKE = 120, 121, 122
S[120] = { sec = 12.4, stay = true, base = 0, start = true, cam = function(t: number) return S[20].cam(math.min(t, 12.1)) end, open = kudaku, shut = S[20].shut }
S[122] = { sec = 26, stay = true, base = 0, start = true, cam = function(t: number) return S[20].cam(t + 19.0) end, open = function(c: any) mitsukaru(c, 19) end }
S[121] = { sec = 9.4, stay = true, base = 0, start = true, cam = function(t: number)
	local y0 = Stage.P.start[2]
	if t < 6.4 then local p, l = view(0, { 1.5, y0 - 1.7, 0.5 }, { 0, y0, 0.35 }, { 1.0, y0 - 1.9, 0.75 }, t / 6.4); return p, l, 42 end
	local u = (t - 6.4) / 3.0 -- 顔を上げた先に、灯りが一つ
	local p, l = view(0, { 0.9, y0 - 2.6, 1.75 }, { 0.5, y0 + 16, 1.2 }, { 0.5, y0 - 2.2, 1.8 }, u); return p, l, 46
end, open = function(c: any)
	local y0 = Stage.P.start[2]
	c.at(0.05, function() c.cast("hero", 0, y0, 0, y0 + 9); local a = c.folk.hero; if a then a.p:play("fallen", { fade = 0 }) end end)
	c.at(0.3, function() Fx.wail(0.5, true) end)
	c.at(0.7, function() c.say("kata3") end)
	c.at(6.3, function() c.blink(); c.pose("hero", "idle") end)
	c.at(6.9, function() c.text("……灯りが、見える。", 2.0) end)
end }

local function finish(c: any)
	if cur ~= c then return end
	cur = nil
	run += 1
	line:show(0)
	if c.s.shut then c.s.shut(c) end
	if c.man then c.man.done() end
	for _, a in c.folk do a.drop() end
	for _, h in c.hidden do h[1].Parent = h[2] end
	if c.s.stay or After.flat then -- その場へ戻る
		skipB.Visible, After.on, Hud.gui.Enabled = false, false, true
		Hud.film(false)
		black.BackgroundTransparency = 0
		for _, b in bars do b.Visible = false end
		ease(black, 0.9, { BackgroundTransparency = 1 })
		local my = run
		task.delay(1, function() if run == my then gui.Enabled = false end end)
		if c.done then c.done() end
		return
	end
	skipB.Visible = false
	black.BackgroundTransparency = 0
	-- 次の章の名を残して、帰る
	local card = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9 }, gui)
	After.card = card
	local nx = Stage.next[Stage.n] or { "", "" }
	Type.new(card, { size = px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.36), color = Color3.fromRGB(158, 152, 140), z = 10, alpha = 0 }):set("つづく"):fade(1, 1.0)
	Type.new(card, { size = px(40), font = "b", ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.48), color = PAPER, z = 10, alpha = 0 }):set(nx[1]):fade(1, 1.2, 0.09)
	Type.new(card, { size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.60), color = Color3.fromRGB(214, 172, 96), z = 10, alpha = 0 }):set(nx[2]):fade(1, 1.6)
	local so = Stage.after(Stage.n) -- まだ遊べない、次の章の予告
	if so then Type.new(card, { size = px(15), ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.74), color = Color3.fromRGB(190, 182, 166), z = 10, alpha = 0 }):set(so.name[1] .. "　" .. so.mark):fade(1, 2.0) end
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
	if After.on then Hud.film(false) end
	gui.Enabled, After.on = false, false
	Hud.gui.Enabled = true
end
function After.play(done: () -> (), key: number?)
	After.close()
	local s = S[key or Stage.n]
	if not s then done() return end
	run += 1
	local id = run
	After.on = true
	Hud.film(true)
	local c: any = { t = 0, s = s, hidden = {}, done = done, job = {}, folk = {} }
	for _, b in bars do b.Visible = true end
	function c.cast(who: string, x: number, y: number, fx: number, fy: number)
		if not RS.Models:FindFirstChild(who) then return end -- 模型がまだ届いていなければ、声だけで続ける
		local p = Puppet.new(who)
		p:play("idle")
		local a = { p = p, cf = CFrame.identity, v = 1, to = 0, skin = {}, lamp = {} }
		for _, o in p.model:GetDescendants() do if o:IsA("MeshPart") then table.insert(a.skin, o); o.Transparency = 1 end end
		function a.face(q: number, r: number) a.cf = CFrame.lookAt(at(s.base, x, y, 0), at(s.base, q, r, 0)) end
		a.face(fx, fy)
		-- 灯りは、顔の斜め前に暖かく、背の縁に冷たく。床へは落とし過ぎない
		for _, l in { { Vector3.new(-0.95, 1.9, -1.35), Color3.fromRGB(255, 208, 160), 1.5 }, { Vector3.new(1.1, 2.0, 1.15), Color3.fromRGB(142, 190, 228), 2.4 } } do
			local g = Instance.new("PointLight")
			g.Color, g.Range, g.Brightness, g.Shadows = l[2], 3.4 * M, 0, false
			local o = Fx.spot(a.cf.Position); g.Parent = o
			table.insert(a.lamp, { o, g, l[1], l[3] })
		end
		if who == "nadakichi" then -- 胸に提げた灯
			local g, o = Instance.new("PointLight"), Fx.spot(a.cf.Position)
			g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(255, 190, 110), 3 * M, 0, false, o
			table.insert(a.lamp, { o, g, Vector3.new(0, 0.95, -0.55), 1.6 })
		end
		function a.drop() p:destroy(); for _, l in a.lamp do l[1]:Destroy() end end
		c.folk[who] = a
		Fx.motes("ash", a.cf.Position + Vector3.new(0, 0.5 * M, 0), Vector3.yAxis, 1)
	end
	function c.pose(who: string, clip: string, speed: number?) local a = c.folk[who]; if a then a.p:play(clip, { restart = true, fade = 0, speed = speed or 1 }) end end
	function c.turn(who: string, x: number, y: number, clip: string) local a = c.folk[who]; if a then a.face(x, y); c.pose(who, clip) end end
	function c.leave(who: string) -- 燃え残りの灰のように、薄れて消える
		local a = c.folk[who]
		if not a then return end
		a.to = 1
		for i = 0, 5 do c.at(i * 0.16, function() Fx.motes("ash", a.cf.Position + Vector3.new(math.random(-6, 6) / 20, 0.3 + i * 0.26, math.random(-6, 6) / 20) * M, Vector3.yAxis, 1) end) end
	end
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
	After.at = s.cam(0) -- 映す所。自分から遠い場面でも、そこの景色を出しておく（Main の cull）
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
	for _, a in c.folk do
		a.p:update(dt, a.cf)
		local v = a.to > a.v and math.min(a.to, a.v + dt / 1.1) or math.max(a.to, a.v - dt / 0.9)
		if v ~= a.v then a.v = v; for _, o in a.skin do o.Transparency = v end end
		for _, l in a.lamp do l[1].CFrame = a.cf * CFrame.new(l[3] * M); l[2].Brightness = l[4] * (c.s.start and 0.35 or 1) * (1 - v) end -- 里は、もともと明るい。顔を白く飛ばさない
	end
	if c.s.frame then c.s.frame(c, dt) end
	local p, l, fov = c.s.cam(c.t)
	local n = os.clock() * 0.5
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, fov
	After.at = p
	cam.CFrame = CFrame.lookAt(p, l) * CFrame.Angles(math.noise(n, 1) * 0.008, math.noise(n, 2) * 0.008, 0)
	if c.t > c.s.sec - 1 and not c.out then c.out = true; ease(black, 0.9, { BackgroundTransparency = 0 }) end
	if c.t >= c.s.sec then finish(c) end
end)
-- 昔の姿の場面を、その場で流す。見終えるか飛ばすと done
function After.memory(done: () -> ()) After.play(done, Stage.n + 10) end
return After
