--!strict
-- 祓い終えた後の、結果の画面。灯籠の灯る祠の前で、戦いの跡と手に入れた物を、一つずつ並べる
local RS, Tween, Run, UIS, Players = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Forge, Assets, Stage, Yokai, C = require(Shared.Forge), require(Shared.Assets), require(Shared.Stage) :: any, require(Shared.Yokai) :: any, require(Shared.Config) :: any
local Hud, Type, Fx = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any, require(script.Parent:WaitForChild("Fx")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local State, Act = RS:WaitForChild("State"), RS:WaitForChild("Net"):WaitForChild("Act")
local me, img = Players.LocalPlayer, Assets.img :: any
local After = require(script.Parent:WaitForChild("After")) :: any
local Result = { go = nil :: (() -> ())?, again = nil :: (() -> ())?, first = true }
local PAPER, INK, GOLD, RED, DIM = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(214, 172, 96), Color3.fromRGB(168, 34, 26), Color3.fromRGB(158, 152, 140)
local W, H = 690, 344
local RARE = { tama = true, tsuno = true, kama = true, kane = true, hashi = true, shiro = true, ore = true, obi = true, kinba = true, hatsuhi = true }
local WORD = { ["極"] = "一筋の乱れもない", ["秀"] = "見事な太刀だった", ["良"] = "危うい所もあった", ["了"] = "それでも、祓った" } :: { [string]: string }
local function at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x), px(y)) end
local gui = make("ScreenGui", { Name = "Result", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local all: any = nil -- いま出ている画面
local id, quick = 0, false
local function text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; o.color = o.color or PAPER; o.z = o.z or 5; return Type.new(parent, o) end
local function tw(o: any, sec: number, to: any, style: any?) Tween:Create(o, TweenInfo.new(quick and 0.01 or sec, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), to):Play() end
function Result.close()
	id += 1
	gui.Enabled, Hud.res = false, false
	if all then all:Destroy(); all = nil end
end
-- r: { sec, list = { { id, name, parry, hurt, fell, rank } } }, haul: 素材の数
function Result.open(r: any, haul: { [string]: number })
	Result.close()
	local my = id
	local function alive(): boolean return my == id end
	local mine = r.list[1]
	for _, q in r.list do if q.id == me.UserId then mine = q end end
	quick = false
	gui.Enabled, Hud.res = true, true
	local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
	all = root
	root.Activated:Connect(function() quick = true end) -- どこかを押すと、並べ終わりまで進む
	-- 景色：ゆっくり寄る。霧が流れ、灯籠の火が揺れる
	local bg = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.02, 1.02), BackgroundTransparency = 1, Image = "rbxassetid://" .. img.bg_shrine, ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, ImageColor3 = Color3.fromRGB(226, 218, 208), ZIndex = 1 }, root)
	Tween:Create(bg, TweenInfo.new(1.8), { ImageTransparency = 0 }):Play()
	Tween:Create(bg, TweenInfo.new(40, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.14, 1.14), Position = UDim2.fromScale(0.53, 0.49) }):Play()
	local lamp = make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. img.res, ImageRectOffset = Vector2.new(256, 0), ImageRectSize = Vector2.new(256, 256), AnchorPoint = Vector2.new(0.5, 0.5), Size = at(210, 210), ImageColor3 = Color3.fromRGB(255, 150, 60), ImageTransparency = 1, ZIndex = 2 }, root)
	local fogs = {}
	for i = 0, 1 do fogs[i + 1] = make("ImageLabel", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1.01, 0.62), BackgroundTransparency = 1, Image = "rbxassetid://" .. img.load_fog, ImageColor3 = Color3.fromRGB(150, 164, 168), ImageTransparency = 1, ZIndex = 2 }, root) end
	local dark = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 7), BorderSizePixel = 0, ZIndex = 3 }, root)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.36, 0.72), NumberSequenceKeypoint.new(0.56, 0.24), NumberSequenceKeypoint.new(1, 0.14) }) }, dark)
	local step
	step = Run.RenderStepped:Connect(function()
		if not alive() then step:Disconnect() return end
		local t, v = os.clock(), (workspace.CurrentCamera :: Camera).ViewportSize
		local vw, vh = math.max(1, v.X), math.max(1, v.Y)
		-- 灯籠は画の中の (0.2, 0.655)。はみ出しぶんと寄りに合わせて付いていく
		local s = bg.Size.X.Scale
		local k = math.max(vw * s / 1024, vh * s / 576)
		lamp.Position = UDim2.fromOffset(vw * bg.Position.X.Scale + (0.2 - 0.5) * 1024 * k, vh * bg.Position.Y.Scale + (0.655 - 0.5) * 576 * k)
		lamp.ImageTransparency = bg.ImageTransparency + (1 - bg.ImageTransparency) * (0.55 + 0.2 * math.noise(t * 2.3, 4))
		local u = t * 0.012 % 1
		for i, f in fogs do f.Position = UDim2.fromScale(u - i + 1, 1.12); f.ImageTransparency = 0.72 + 0.28 * bg.ImageTransparency end
	end)
	local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 4 }, root)

	-- 題字（縦）：墨の一筆の上に、祓い了
	local brush = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(262, 150), Size = at(330, 118), Rotation = 90, BackgroundTransparency = 1, Image = "rbxassetid://" .. img.fx_musou, ImageRectSize = Vector2.new(1024, 340), ImageColor3 = Color3.fromRGB(5, 5, 7), ImageTransparency = 0.12, ZIndex = 4 }, box)
	local wipe = make("UIGradient", { Transparency = NumberSequence.new(1) }, brush)
	local big = text({ size = 66, font = "b", lead = 1.08, anchor = Vector2.new(0.5, 0), pos = at(262, 34), alpha = 0 }, box):set("祓\nい\n了")
	local down, lv = "", RS:WaitForChild("State"):GetAttribute("Level") or 1
	for _, c in utf8.codes(Stage.name[Stage.n][1]) do down ..= (down == "" and "" or "\n") .. utf8.char(c) end
	local chap = text({ size = 13, lead = 1.2, anchor = Vector2.new(0.5, 0), pos = at(206, 40), color = GOLD, alpha = 0 }, box):set(down)

	-- 右側：戦いの跡
	local X = 336
	local head = text({ size = 14, align = 0, pos = at(X, 2), color = DIM, alpha = 0 }, box):set(Yokai.list[Stage.boss[Stage.n]].name .. (Stage.n == 6 and "、祓い了。その名は、もう、誰も知らない" or Stage.soul[Stage.n] ~= "" and "、祓い了。その名は、" .. Stage.soul[Stage.n] or "、祓い了。初日が、昇る") .. (lv > 1 and "　難しさ　" .. C.level[lv].name or ""))
	pic("thin", { Position = at(X, 24), Size = at(352, 4), ImageColor3 = GOLD, ImageTransparency = 0.5, ZIndex = 4 }, box)
	local lines = {}
	for i, d in { { mine.best and "戦いの刻　自分の最も速い記録" or "戦いの刻", r.sec, function(v: number): string return (v >= 60 and v // 60 .. "分" or "") .. v % 60 .. "秒" end }, { "見切り", mine.parry, function(v: number): string return v .. "回" end }, { "受けた傷", mine.hurt, function(v: number): string return v .. "回" end } } :: { any } do
		local y = 36 + (i - 1) * 31
		local a = text({ size = 15, align = 0, pos = at(X, y + 3), color = DIM, alpha = 0 }, box):set(d[1])
		local b = text({ size = 21, align = 1, anchor = Vector2.new(1, 0), pos = at(X + 222, y - 1), alpha = 0 }, box):set(d[3](0))
		local l = make("Frame", { Position = at(X, y + 27), Size = at(0, 1), BackgroundColor3 = DIM, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 4 }, box)
		lines[i] = { a = a, b = b, l = l, v = d[2], f = d[3] }
	end
	-- 評：朱の判
	local seal = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(X + 298, 72), Size = at(84, 84), Rotation = -5, BackgroundTransparency = 1, Image = "rbxassetid://" .. img.res, ImageRectSize = Vector2.new(256, 256), ImageColor3 = RED, ImageTransparency = 1, ZIndex = 5 }, box)
	local sealS = make("UIScale", { Scale = 1 }, seal)
	local mark = text({ size = 50, ruby = false, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), alpha = 0, z = 6 }, seal):set(mine.rank)
	local word = text({ size = 12, anchor = Vector2.new(0.5, 0), pos = at(X + 298, 118), color = PAPER, alpha = 0 }, box):set(WORD[mine.rank] or "")

	-- 手に入れた物：札が一枚ずつ返る
	local gotName = text({ size = 14, align = 0, pos = at(X, 142), color = DIM, alpha = 0 }, box):set("手に入れた物")
	pic("thin", { Position = at(X, 162), Size = at(352, 4), ImageColor3 = GOLD, ImageTransparency = 0.5, ZIndex = 4 }, box)
	local cards = {}
	local kinds = {}
	for _, k in Forge.itemOrder do if (haul[k] or 0) > 0 then table.insert(kinds, k) end end
	local two = #kinds > 5
	local cw, ch, gap = two and 50 or 62, two and 60 or 78, two and 6 or 10
	local per = two and math.ceil(#kinds / 2) or #kinds
	if two then cw = 58 end
	local lit
	local function show(c: any)
		lit = c
		gotName:set(Forge.items[c.k].name .. "　×" .. haul[c.k]); gotName:color(RARE[c.k] and GOLD or PAPER)
		for _, q in cards do q.rim.Transparency = q == c and 0.1 or RARE[q.k] and 0.45 or 0.8 end
	end
	for i, k in kinds do
		local col, row = (i - 1) % per, (i - 1) // per
		local f = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(X + cw / 2 + col * (cw + gap), 172 + ch / 2 + row * (ch + 5)), Size = at(cw, ch), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 5 }, box)
		make("UICorner", { CornerRadius = UDim.new(0, px(3)) }, f)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(RARE[k] and Color3.fromRGB(66, 44, 22) or Color3.fromRGB(38, 38, 42), Color3.fromRGB(14, 13, 16)) }, f)
		local rim = make("UIStroke", { Color = RARE[k] and GOLD or PAPER, Thickness = 1, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		local s = make("UIScale", { Scale = 1 }, f)
		local z = two and 42 or 52
		if RARE[k] then make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. img.res, ImageRectOffset = Vector2.new(256, 0), ImageRectSize = Vector2.new(256, 256), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, px(z / 2 + 2)), Size = at(z + 6, z + 6), ImageColor3 = GOLD, ImageTransparency = 0.45, ZIndex = 5 }, f) end
		Hud.icon(k, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(2)), Size = at(z, z), ZIndex = 6 }, f)
		text({ size = two and 13 or 15, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -px(1)), color = RARE[k] and GOLD or PAPER, z = 6 }, f):set("×" .. haul[k])
		local c = { f = f, s = s, k = k, rim = rim }
		f.Activated:Connect(function() if quick or lit then Fx.sound("paper", nil, 0.4, 1.2); show(c) end end)
		cards[i] = c
	end

	-- 仲間の評（左下）
	local mates = {}
	for _, q in r.list do
		if q.id == mine.id or #mates >= 7 then continue end
		local f = make("CanvasGroup", { AnchorPoint = Vector2.new(0, 1), Position = at(0, H - #mates * (#r.list > 4 and 26 or 30)), Size = at(190, 26), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, box)
		pic("band", { Size = UDim2.fromScale(1, 1), Position = at(-14, 0), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 4 }, f)
		local face = make("ImageLabel", { Position = at(6, 2), Size = at(22, 22), BackgroundColor3 = INK, BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, q.id) .. "&w=48&h=48", ZIndex = 5 }, f)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, face)
		make("TextLabel", { Position = at(34, 0), Size = at(100, 26), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = px(13), TextColor3 = PAPER, Text = q.name, FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold), ZIndex = 5 }, f)
		text({ size = 20, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0, px(150), 0.5, 0), color = Color3.fromRGB(214, 84, 62) }, f):set(q.rank)
		local tick = make("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, px(168), 0.5, 0), Size = at(24, 24), Rotation = -6, BackgroundTransparency = 1, Image = "rbxassetid://" .. img.res, ImageRectSize = Vector2.new(256, 256), ImageColor3 = RED, ImageTransparency = 1, ZIndex = 5 }, f)
		table.insert(mates, { f = f, id = q.id, tick = tick })
	end

	local wasGoing: any = nil
	-- 帰る
	local go = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = at(X + 352, H + 4), Size = at(170, 48), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 5 }, box)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(116, 28, 20), ImageTransparency = 0.05, ZIndex = 5 }, go)
	local goS = make("UIScale", { Scale = 1 }, go)
	local goT = text({ ruby = false, size = 18, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 6 }, go):set("灯ノ里へ帰る")
	-- もう一度：仲間がいる時は、全員の印がそろうと、道の始めから
	local re = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = at(X + 178, H + 4), Size = at(178, 48), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 5 }, box)
	local reI = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.05, ZIndex = 5 }, re)
	local reS = make("UIScale", { Scale = 1 }, re)
	local reT = text({ ruby = false, size = 18, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = GOLD, z = 6 }, re):set("もう一度")
	local note = text({ size = 12, align = 1, anchor = Vector2.new(1, 0), pos = at(X + 346, H + 8), color = DIM }, box)
	local sent, ready, told = false, false, not Result.first
	local function tell(stay: boolean, f: () -> ()) -- 続きが気になる短い場面は、初めて終えた時だけ、選んだ後に一度
		if told then f() return end
		told = true
		gui.Enabled = false
		After.play(function() if stay and alive() then gui.Enabled = true; After.close() end; f() end) -- 帰る時は、黒い幕のまま見送る
	end
	Result.again = function()
		if not alive() or not ready or sent then return end
		Fx.sound("stamp", nil, 0.7)
		tell(true, function() Act:FireServer("again") end)
	end
	re.Activated:Connect(function() (Result.again :: any)() end)
	re.MouseEnter:Connect(function() reS.Scale = 1.04 end)
	re.MouseLeave:Connect(function() reS.Scale = 1 end)
	Result.go = function()
		if not alive() or not ready or sent then return end
		sent = true
		Fx.sound("bell", nil, 0.7); ink.ImageColor3 = INK
		tell(false, function() Act:FireServer("leave") end)
	end
	go.Activated:Connect(function() (Result.go :: any)() end)
	go.MouseEnter:Connect(function() goS.Scale = 1.04 end)
	go.MouseLeave:Connect(function() goS.Scale = 1 end)

	task.spawn(function()
		local function rest(sec: number): boolean local t = 0; while t < sec and not quick and alive() do t += task.wait() end; return alive() end
		Fx.sound("soul", nil, 0.5)
		if not rest(0.9) then return end
		Fx.sound("swing_heavy", nil, 0.5, 0.8)
		local t = 0
		while t < 0.3 and alive() and not quick do -- 筆が上から下へ走る
			t += task.wait()
			local h = math.clamp(t / 0.3, 0.02, 0.95)
			wipe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(h, 0), NumberSequenceKeypoint.new(h + 0.03, 1), NumberSequenceKeypoint.new(1, 1) })
		end
		if not alive() then return end
		wipe.Transparency = NumberSequence.new(0)
		big:fade(1, quick and 0.01 or 0.35, quick and 0 or 0.16); chap:fade(1, 0.6)
		Fx.sound("bell", nil, 0.6, 0.8)
		if not rest(1.0) then return end
		head:fade(1, 0.4)
		for _, l in lines do -- 数字が上がっていく
			l.a:fade(1, 0.2); l.b:show(1); tw(l.l, 0.35, { Size = at(222, 1) })
			local u = 0
			while u < 1 and alive() and not quick do
				u = math.min(1, u + task.wait() / 0.4)
				l.b:set(l.f(math.floor(l.v * (1 - (1 - u) ^ 2) + 0.5)))
			end
			if not alive() then return end
			l.b:set(l.f(l.v))
			if not quick then Fx.sound("step", nil, 0.5, 1.2) end
			if not rest(0.12) then return end
		end
		if not rest(0.35) then return end
		sealS.Scale = quick and 1 or 2.2
		tw(seal, 0.12, { ImageTransparency = 0 }); mark:fade(1, 0.1)
		tw(sealS, 0.16, { Scale = 1 }, Enum.EasingStyle.Quint)
		word:fade(1, 0.8)
		task.delay(quick and 0 or 0.13, function() -- 判が落ちて、画面がわずかに揺れる
			Fx.sound("stamp", nil, 1, 0.75); Fx.sound("slam", nil, 0.35, 1.2); Fx.haptic(true)
			for i = 1, 5 do if not alive() then return end; box.Position = UDim2.new(0.5, math.random(-3, 3), 0.5, math.random(-3, 3)); task.wait(0.025) end
			if alive() then box.Position = UDim2.fromScale(0.5, 0.5) end
		end)
		if not rest(0.7) then return end
		gotName:fade(1, 0.3)
		for i, c in cards do
			c.f.Visible = true
			c.f.Size = quick and at(cw, ch) or at(2, ch)
			tw(c.f, 0.2, { Size = at(cw, ch) })
			show(c)
			if not quick then Fx.sound(RARE[c.k] and "kin" or "paper", nil, RARE[c.k] and 0.5 or 0.6, RARE[c.k] and 0.9 or 0.92 + i * 0.03) end
			if not rest(RARE[c.k] and 0.55 or 0.3) then return end
		end
		for _, q in mates do q.f.Visible = true; if not rest(0.12) then return end end
		if not rest(0.3) then return end
		go.Visible, re.Visible = true, true
		task.delay(0.7, function() ready = true end) -- 連打のまま、うっかり帰らないように
		while alive() do
			local left = math.max(0, math.ceil((State:GetAttribute("LeaveAt") or 0) - workspace:GetServerTimeNow()))
			local n, of, on = 0, 0, me:GetAttribute("Again") == true
			for _, p in Players:GetPlayers() do if not p:GetAttribute("Going") then of += 1; if p:GetAttribute("Again") then n += 1 end end end
			if sent and me:GetAttribute("Going") == nil and wasGoing then sent = false; ink.ImageColor3 = Color3.fromRGB(116, 28, 20) end -- 出発できなかった
			wasGoing = me:GetAttribute("Going")
			goT:set(sent and "霧の中を、帰る" or "灯ノ里へ帰る")
			reT:set(of > 1 and (on and "もう一度　" .. n .. "/" .. of or "もう一度？　" .. n .. "/" .. of) or "もう一度")
			reI.ImageColor3 = on and Color3.fromRGB(116, 28, 20) or INK
			for _, q in mates do local p = Players:GetPlayerByUserId(q.id); q.tick.ImageTransparency = p and p:GetAttribute("Again") and 0 or 1; q.f.GroupTransparency = p and not p:GetAttribute("Going") and 0 or 0.55 end
			note:set(on and n < of and "全員の印がそろうと、始まる" .. (left <= 30 and "　あと" .. left .. "秒" or "") or left > 0 and left <= 30 and "あと" .. left .. "秒で帰る" or "")
			task.wait(0.25)
		end
	end)
end
-- 見せるだけの確かめ用：一気に並べる
function Result.rush() quick = true end
UIS.InputBegan:Connect(function(i: InputObject)
	if not Hud.res then return end
	if i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonA then if Result.go then Result.go() end; quick = true end
end)
return Result
