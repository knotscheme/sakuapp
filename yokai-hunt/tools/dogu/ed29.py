import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/shared/Config.luau',("	run = 6.0, drawn = 4.3, walk = 2.0, -- m/s","	run = 6.6, drawn = 4.3, brisk = 3.1, walk = 2.0, -- m/s。run: 駆ける（息を使う）、brisk: ふだんの早歩き"),
("-- 奥義の気：斬る・見切る","C.dash = { hold = 0.2, sec = 7, back = 4.5, wait = 0.5, again = 0.3 } -- 「跳」を押し続けて駆け出すまで、息の続く秒数、満ちるまでの秒数、休み始めるまで、切れた後にまた駆けられる量\n-- 奥義の気：斬る・見切る"))
ed('rbx/src/client/Hud.luau',
("local kiB = bar(MW * 0.8, px(5), UDim2.fromOffset(0, px(18)), GOLD, me, \"thin\")","local kiB = bar(MW * 0.8, px(5), UDim2.fromOffset(0, px(18)), GOLD, me, \"thin\")\nlocal airB = bar(MW * 0.62, px(4), UDim2.fromOffset(0, px(27)), Color3.fromRGB(168, 200, 132), me, \"thin\") -- 息。満ちている時は隠す\nairB.b.Visible = false\nlocal airT = 0\nfunction Hud.breath(v: number, out: boolean)\n	if v < 0.999 then airT = os.clock() end\n	airB.b.Visible = os.clock() - airT < 0.5\n	if not airB.b.Visible and airB.v == 1 then return end\n	airB.v = v\n	airB.f.Size, airB.g.Size = UDim2.fromScale(v, 1), UDim2.fromScale(v, 1)\n	airB.i.ImageColor3 = out and Color3.fromRGB(196, 84, 60) or Color3.fromRGB(168, 200, 132)\nend"),
("""now = not Hud.calm and (name == "attack\"""","""now = name == "jump" or not Hud.calm and (name == "attack\""""))
ed('rbx/src/client/Main.client.luau',
("local sprint = false\n","local Dash = require(script.Parent:WaitForChild(\"Dash\"))\n"),
("ButtonL3 then sprint = true end","ButtonL3 then Dash.sprint = true end"),("ButtonL3 then sprint = false end","ButtonL3 then Dash.sprint = false end\n	if KEYS[i.KeyCode] == \"jump\" then Hud.press.jump(false) end"),
("Hud.press.heavy(false); sprint = false --","Hud.press.heavy(false); Dash.clear() --"),
("UIS.WindowFocusReleased:Connect(function() sprint = false;","UIS.WindowFocusReleased:Connect(function() Dash.clear();"),
("""	if not d or not r or not h or st.mode""","""	if not r or not h then return end
	-- つかめる物があれば、触れた瞬間に。それ以外は、短く離せば跳び、押し続ければ駆ける
	local now_ = d and (W.ride or (W:near(r.Position, phase() == "path" and Mobs.list or nil)))
	if now_ then Dash.clear() elseif not Dash.press(d) then return end
	if st.mode"""),
("""		local want = sprint or dist > 9""","""		local run = Dash.step(dt, dir.Magnitude > 0.1 and not W:busy() and not W.ride)
		local want = run or dist > 9"""),
("os.clock() - st.lastFight > (sprint and 0.1 or 2.2)","os.clock() - st.lastFight > (run and 0.1 or 2.2)"),
("(st.drawn and C.player.drawn or (sprint or Hud.touch or dir.Magnitude > 0.1 and fighting()) and C.player.run or C.player.walk * 1.5)","(run and C.player.run or (st.drawn or dir.Magnitude > 0.1 and fighting()) and C.player.drawn or C.player.brisk)"),
("""	local z0 = r.Position.Z
	h.AutoRotate = false
""","""	local z0 = r.Position.Z
	h.AutoRotate = false
	if st.mode ~= "free" then Dash.step(dt, false) end
	Hud.breath(Dash.v, Dash.out)
"""),
("""		if sp > 2.4 then p:play("run", { fade = 0.2, speed = sp / 4.79 }) elseif""","""		if sp > 3.7 then p:play("run", { fade = 0.2, speed = sp / 4.79 }) elseif sp > 1.9 then p:play("brisk", { fade = 0.22, speed = sp / 2.27 }) elseif"""),
("""左下を押して動かし、歩く" or "WASD で歩く\"""","""左下で歩く。「跳」を長く押すと駆ける" or "WASD で歩く。Shift で駆ける\""""))
ed('rbx/src/client/Village.luau',
("	local sprint, stick = false, Vector2.zero","	local stick = Vector2.zero\n	local Dash = require(script.Parent:WaitForChild(\"Dash\")) :: any"),
("ButtonL3 then sprint = true end","ButtonL3 then Dash.sprint = true end"),("ButtonL3 then sprint = false end","ButtonL3 then Dash.sprint = false end; if JUMP[i.KeyCode] then Hud.press.jump(false) end"),
("(function() sprint = false; stick","(function() Dash.clear(); stick"),
("		if not d or not r or not h or not began","		if not r or not h then return end\n		if d and (W.ride or (W:near(r.Position))) then Dash.clear() elseif not Dash.press(d) then return end\n		if not began"),
("busy and 0 or (sprint or Hud.touch) and C.player.run * M or C.player.walk * 1.6 * M","busy and 0 or (Dash.step(dt, dir.Magnitude > 0.1, true) and C.player.run or C.player.brisk) * M -- 里では、息は切れない"),
("""elseif sp > 2.4 then a.p:play("run", { fade = 0.2, speed = sp / 4.79 })""","""elseif sp > 3.7 then a.p:play("run", { fade = 0.2, speed = sp / 4.79 }) elseif sp > 1.9 then a.p:play("brisk", { fade = 0.22, speed = sp / 2.27 })"""))
ed('rbx/src/client/Kami.luau',
("""	for i, w in { 0.20, 0.055 } do""","""	-- 曙光：刃文に沿う細い光（茜から金へ）、走る光、満ちた時の滲み。刃の反りに合わせて曲げる
	for i, w in { 0.034, 0.075, 0.17 } do"""),
("b.FaceCamera, b.Segments, b.Width0, b.Width1 = self.a, self.b, true, 1, w * u, w * 0.5 * u","b.FaceCamera, b.Segments, b.Width0, b.Width1 = self.a, self.b, true, 14, w * size, w * 0.7 * size\n		b.CurveSize0, b.CurveSize1 = 0.22 * size, 0.22 * size"),
("tostring(img.fx_tailglow or 0)","tostring(img.fx_line or 0)"),
("b.Color, b.LightEmission, b.LightInfluence, b.Brightness, b.Enabled = ColorSequence.new(i == 1 and HOT or GOLD), 1, 0, 1, false","b.Color, b.LightEmission, b.LightInfluence, b.Brightness, b.Enabled = i == 2 and ColorSequence.new(Color3.fromRGB(255, 236, 190)) or ColorSequence.new({ ColorSequenceKeypoint.new(0, AKANE), ColorSequenceKeypoint.new(0.55, HOT), ColorSequenceKeypoint.new(1, GOLD) }), 1, 0, i == 2 and 2 or 1.3, false"),
("local HOT, GOLD, DEEP =","local AKANE = Color3.fromRGB(214, 58, 48)\nlocal HOT, GOLD, DEEP ="),
("	self.spark = Fx.spot(Vector3.zero)\n","""	-- 振った跡：切っ先が、金から茜へ消える線を引く
	self.tail = Instance.new("Trail")
	self.t0, self.t1 = Instance.new("Attachment"), Instance.new("Attachment")
	self.t0.Parent, self.t1.Parent = host, host
	self.tail.Attachment0, self.tail.Attachment1, self.tail.Lifetime, self.tail.MinLength, self.tail.FaceCamera = self.t0, self.t1, 0.26, 0.05, false
	self.tail.LightEmission, self.tail.LightInfluence, self.tail.Enabled = 1, 0, false
	self.tail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 150)), ColorSequenceKeypoint.new(0.4, GOLD), ColorSequenceKeypoint.new(1, AKANE) })
	self.tail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	self.tail.Parent = host
	self.spark = Fx.spot(Vector3.zero)
"""),
("	local g = Instance.new(\"PointLight\")","""	-- 金箔。振った時だけ、数枚舞う
	self.flake = Fx.embers(self.spark, GOLD, 0)
	self.flake.Size, self.flake.Speed, self.flake.Lifetime, self.flake.Drag = NumberSequence.new(0.11 * u, 0.05 * u), NumberRange.new(1.5, 5), NumberRange.new(0.5, 1.1), 3
	self.flake.Acceleration, self.flake.SpreadAngle = Vector3.new(0, -5, 0), Vector2.new(180, 180)
	local g = Instance.new("PointLight")"""),
("	self.a.WorldPosition, self.b.WorldPosition = w * (Vector3.new(-0.010, 0.05, 0) * m), w * (Vector3.new(0.085, self.len - 0.03, 0) * m)\n","""	local L = self.len / 0.74 -- 刃の線は「初日」の実寸から（tools/swords.py）
	self.a.WorldCFrame = w * CFrame.new(-0.012 * m, 0.05 * L * m, 0) * CFrame.Angles(0, 0, math.pi / 2 - 0.02)
	self.b.WorldCFrame = w * CFrame.new(0.104 * m, 0.727 * L * m, 0) * CFrame.Angles(0, 0, math.pi / 2 - 0.35)
	-- 振りの速さ。速く抜けた瞬間に、切っ先で小さな日輪がきらめく
	local tip = w * Vector3.new(0.118 * m, self.len * m, 0)
	local quick = dt > 0 and self.tip and (tip - self.tip).Magnitude / dt / m or 0
	self.tip = tip
	local going = out and on and quick > 7 and quick < 90
	self.t0.WorldPosition, self.t1.WorldPosition = tip, w * Vector3.new(0.075 * m, self.len * 0.78 * m, 0)
	self.tail.Enabled = going
	self.wait = math.max(0, (self.wait or 0) - dt)
	if going and quick > 11 and self.wait <= 0 and far < 90 then
		self.wait = 0.32
		Fx.card(tip, "glint", 1.5 * u * (1 + warm), 0, GOLD, 0.24, 1.5, 2.6)
		Fx.card(tip, "ring", 0.7 * u * (1 + warm), 0, HOT, 0.28, 2.4, 2)
		self.flake:Emit(math.floor(5 + 7 * warm))
	end
"""),
("	for i, b in self.beams do b.Enabled = on and self.see > 0.03; b.Transparency = NumberSequence.new(1 - self.see * f * ((i == 1 and 0.20 or 0.26) + 0.42 * warm)) end\n","""	-- 夜明けの進み：根元から warm の所まで明るい。走る光は、熱いほど間を置かず走る
	local seen = self.see * f
	local edge = math.clamp(warm, 0.02, 0.9)
	local function dawn(dim: number, lit: number): NumberSequence
		if warm > 0.97 then return NumberSequence.new(1 - seen * lit) end
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - seen * (warm > 0.05 and lit or dim)), NumberSequenceKeypoint.new(edge, 1 - seen * (warm > 0.05 and lit or dim)), NumberSequenceKeypoint.new(math.min(0.98, edge + 0.08), 1 - seen * dim), NumberSequenceKeypoint.new(1, 1 - seen * dim) })
	end
	self.beams[1].Transparency, self.beams[3].Transparency = dawn(0.62, 0.95), dawn(0.07, 0.42)
	local gap = 3.4 - 2.2 * warm
	self.glide = (self.glide or 0) + dt / gap
	if self.glide >= 1 then self.glide -= 1 end
	local c = (self.glide * gap) / 0.7 * 1.3 - 0.15 -- 0.7 秒で根元から切っ先へ
	if c > -0.14 and c < 1.14 then
		local k: { NumberSequenceKeypoint } = {}
		for i = 0, 12 do local q = i / 12; table.insert(k, NumberSequenceKeypoint.new(q, 1 - seen * 0.95 * math.clamp(1 - math.abs(q - c) / 0.15, 0, 1))) end
		self.beams[2].Transparency = NumberSequence.new(k)
		self.beams[2].Enabled = on and self.see > 0.03
	else self.beams[2].Enabled = false end
	self.beams[1].Enabled, self.beams[3].Enabled = on and self.see > 0.03, on and self.see > 0.03 and far < 120
"""))
