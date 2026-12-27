--!strict
-- 書き物から、物語の映像を見直す。里にいるまま、自分の画面にだけ、その章の舞台を組み立てて流す
local RS, Players, Lighting = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Set, Stage, C = require(Shared.Set), require(Shared.Stage) :: any, require(Shared.Config)
local Hud, Fx, Type, After, Props = require(script.Parent:WaitForChild("Hud")), require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Type")), require(script.Parent:WaitForChild("After")) :: any, require(script.Parent:WaitForChild("Props")) :: any
local M = C.M
local me = Players.LocalPlayer
local Replay = { on = false, ask = nil :: ((number) -> ())?, hide = nil :: (() -> { Instance })? }
local make, px = Hud.make, Hud.px
local gui = make("ScreenGui", { Name = "Replay", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(5, 5, 7), BorderSizePixel = 0 }, gui)
local note = Type.new(gui, { size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(214, 206, 190), z = 3 })
local function light(p: Vector3, color: Color3, range: number, k: number, parent: Instance)
	local o = Instance.new("Part")
	o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.Transparency, o.Size, o.CFrame = true, false, false, false, 1, Vector3.one, CFrame.new(p)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = color, range, k, false, o
	o.Parent = parent
end
-- 舞台を組む。重くならないよう、少しずつ
local function build(ch: number): Folder
	local kit = RS:FindFirstChild("Kit" .. ch) :: Instance
	local set = Instance.new("Folder")
	set.Name = "Scene"
	local n, q = 0, Set.of(ch)
	Set.lay(set, function(k) return kit:FindFirstChild(k) end, q, nil, function() n += 1; if n % 60 == 0 then task.wait() end end)
	if ch == 1 then return set end
	for _, l in Stage.data.light do light(Props.at(l[1], l[2], l[3]), l[6] == 1 and Color3.fromRGB(150, 184, 200) or l[6] == 2 and Color3.fromRGB(255, 96, 54) or Color3.fromRGB(255, 156, 80), math.min(60, l[4] * 1.4), l[5], set) end
	for _, l in Stage.data.list do if l[1] == "Toro" then light(Props.at(l[2], l[3], l[4] + 1.33 * l[7]), Color3.fromRGB(255, 168, 84), 13, 0.9, set) end end
	local function put(k: string, cf: CFrame)
		local src, b = kit:FindFirstChild(k), q.mesh[k]
		if not src or not b then return end
		local p = src:Clone() :: any
		p.Size, p.CFrame, p.Parent = Vector3.new(b[5], b[7], b[6]) * M, cf * CFrame.new(Props.at(b[2], b[3], b[4])), set
	end
	if ch == 2 then local b = Stage.data.pt.bell; put("BellBronze", Props.cf(b[1], b[2], b[3])) end
	if ch == 3 then
		for _, w in { { CFrame.new(Props.at(0, -70, -0.9)), Vector3.new(118, 0.04, 200) }, { CFrame.new(Props.at(0, 110, -2.52)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.03, 33, 33), true } } :: { any } do
			local p = Fx.spot(w[1].Position) :: any
			p.Shape, p.Size, p.CFrame, p.Transparency, p.Color, p.Material, p.Reflectance = w[3] and Enum.PartType.Cylinder or Enum.PartType.Block, w[2] * M, w[1], w[3] and 0.35 or 0.16, Color3.fromRGB(24, 34, 35), Enum.Material.SmoothPlastic, 0.05
			p.Parent = set
		end
	end
	return set
end
-- film: { 章, 場面… }。章が 0 なら、舞台はいらない
function Replay.play(film: { number }, done: () -> ())
	if Replay.on then return end
	Replay.on = true
	local ch, i = film[1], 1
	local back: { () -> () } = {}
	local function stop()
		for _, f in back do local ok, e = pcall(f); if not ok then warn(e) end end -- 何があっても、里へ戻す
		Replay.on = false
		gui.Enabled = false
		done()
	end
	local function go()
		i += 1
		if not film[i] then stop() return end
		if i > 2 then task.wait(0.25) end
		After.flat = true -- 次の章の名は、出さない
		After.play(function() After.flat = false; if film[i + 1] then gui.Enabled = true end; task.defer(go) end, film[i])
		task.delay(0.2, function() if After.on then gui.Enabled = false end end)
	end
	if ch == 0 then go() return end
	note:set("映像の支度をしています"); gui.Enabled = true
	task.spawn(function()
		if Replay.ask then Replay.ask(ch) end
		local t, kit = 0, nil :: Instance?
		while t < 45 do
			kit = RS:FindFirstChild("Kit" .. ch)
			if kit and #kit:GetChildren() >= ((kit:GetAttribute("N") or 1e9) :: number) then break end
			kit = nil; t += task.wait(0.1)
		end
		if not kit then note:set("いまは、見られないようだ。少し待って、もう一度"); task.wait(2.2); stop() return end
		-- 里を隠し、その章の空気にする
		local map, char = workspace:FindFirstChild("Map"), me.Character
		local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local held = r and r.Anchored
		if r then r.Anchored = true end
		local air, tone = Lighting:FindFirstChild("Atmosphere") :: any, Lighting:FindFirstChild("Color") :: any
		local sky, was, tint = {} :: any, {}, tone and { tone.TintColor, tone.Saturation }
		for _, k in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient" } do sky[k] = (Lighting :: any)[k] end
		if air then for _, k in { "Density", "Offset", "Color", "Decay", "Glare", "Haze" } do was[k] = air[k] end end
		Stage.use(ch)
		local still = (Fx.spot(Vector3.zero, 1).Parent :: Instance):GetChildren()
		local ok, set = pcall(build, ch)
		local gone: { any } = {}
		table.insert(back, function()
			for _, g in gone do pcall(function() g[1].Parent = g[2] end) end -- その間に消えた火の粉などは、戻せなくてよい
			if ok then set:Destroy() end
			Stage.use(1)
			if map then map.Parent = workspace end
			for k, v in sky do (Lighting :: any)[k] = v end
			if air then for k, v in was do air[k] = v end end
			if tone and tint then tone.TintColor, tone.Saturation = tint[1], tint[2] end
			if r and r.Parent and not held then r.Anchored = false end
		end)
		if not ok then warn(set); note:set("いまは、見られないようだ。少し待って、もう一度"); task.wait(2.2); stop() return end
		if map then map.Parent = nil end
		for _, o in Replay.hide and Replay.hide() or {} do table.insert(gone, { o, o.Parent }) end
		for _, o in still do if o.Parent then table.insert(gone, { o, o.Parent }) end end -- 里の灯りと煙
		for _, g in gone do g[1].Parent = nil end
		if air then Set.sky(air, Lighting, ch) end
		if tone then tone.TintColor, tone.Saturation = Color3.new(0.93, 1, 0.98), -0.22 end
		set.Parent = workspace
		task.wait(0.4) -- 絵が届く間
		go()
	end)
end
return Replay
