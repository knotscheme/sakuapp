--!strict
-- 一章「約束」の道のり：迷い竹・木こりの家・三本の斧。調べる物と、段階ごとの道しるべ
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config)
local M = C.M
local Path, House, Room = require(Shared.Path), require(Shared.House), require(Shared.Room)
return function(X: any): any
	local Act, Hud, Fx, Puppet, Note, State, map, models, st, root, phase = X.Act, X.Hud, X.Fx, X.Puppet, X.Note, X.State, X.map, X.models, X.st, X.root, X.phase
	local Q: any = { LOOK = {}, note = nil }
	local LOOK: { any }
	-- 霧の奥に立つ人影。近づくと、紙になって散る
	local shadow: any = nil
	local function watcher()
		Fx.sound("drag", Fx.spot(Vector3.new(0, 2, -84 * M), 9), 0.8, 0.8)
		if shadow then shadow.p:destroy() end
		local p = Puppet.new("katashiro")
		for _, o in p.model:GetDescendants() do
			if o:IsA("SurfaceAppearance") then o:Destroy() elseif o:IsA("BasePart") then o.Color, o.Material, o.CastShadow = Color3.fromRGB(12, 14, 15), Enum.Material.SmoothPlastic, false end
		end
		p:play("idle")
		shadow = { p = p, cf = CFrame.new(0.4 * M, 0, -112.5 * M), t = os.clock() }
		p:update(0, shadow.cf)
	end
	local function watch(dt: number, r: BasePart)
		local s = shadow
		if not s then return end
		s.p:update(dt * 0.4, s.cf)
		if (r.Position - s.cf.Position).Magnitude < 9.5 * M or os.clock() - s.t > 40 then
			shadow = nil
			s.p:destroy()
			Fx.papers(s.cf.Position + Vector3.new(0, 3.5, 0), 14)
			Fx.sound("leaf3", s.cf.Position, 0.8, 0.8)
		end
	end
	local STEP: { [string]: { string } } = {
		trace = { "開けた場所に出た。誰かが、ここで休んでいた。" },
		fork = { "奥で、鉄を引きずる音がした。", "……道の先に、誰か立っている。" },
		hut = { "西の霧が、薄くなった。", "竹の間に、家が一軒。……囲炉裏の火が、見える。" },
		out = { "一人を山へやり、残る五人が食べていく。", "この家の者は、それを知っていたのか。", "……外で、何かが鳴った。" },
		rain = { "背後で、傘の骨が鳴った。" },
		axe = { "竹に立てかけてあった傘が、消えている。", "切り株に、斧が三本。……家の柱を打ったのは、どれだろう。" },
		wind = { "斧を抜くと、北の霧が、風に押されて流れた。" },
		name = { "獣が消えて、森が静かになった。", "懐には、綴から預かった帳面がある。", "ここまでに見た物を、三つの欄に、寄せてみよう。" },
		last = { "霧が、退いていく。", "奥で、鉄を引きずる音がする。", "……弥助。その名を、持っていこう。" },
	}
	local MARK = { low = "腰ほどの低い所に、小さななた目が三つ。子どもの手が、届く高さだ。", high = "大人の目の高さに、深いなた目が三つ。子どもの手は、届かない。", none = "印はない。竹の肌が、濡れているだけだ。" }
	local function spottedFar(p: Vector3): number local r = root(); return r and ((r.Position - p) * Vector3.new(1, 0, 1)).Magnitude / M or 1e9 end
	LOOK = {
		{ -1.9, -157.5, "近道の札を読む", function() Act:FireServer("look", "skip") end, "start" },
		{ 1.3, -114.2, "落ちている紙を読む", function() st.note = true; Act:FireServer("look", "paper"); Hud.paper("おとうが\nまよわないように", "子どもの字だ。\n低い所で書いたのか、紙の下だけが汚れている。\n道の印も、この子が付けたのだろう。\n背は、大人の腰ほど。") end },
		{ -7.2, -109.6, "地蔵に手を合わせる", function() Act:FireServer("look", "jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "三つ並んだ地蔵。前掛けは、古いのに、ほつれが繕ってある。", "傷と水が、元に戻った。" }) end },
		{ 1.6, -137.2, "地蔵に手を合わせる", function() Act:FireServer("look", "jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "傷と水が、元に戻った。" }) end },
		{ 5.4, -35.2, "地蔵に手を合わせる", function() Act:FireServer("look", "jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "傷と水が、元に戻った。" }) end },
		{ -8.6, -61, "書き付けを読む", function() Act:FireServer("look", "memo"); Hud.paper("米 三俵\n残る家の者 五人へ", "村の寄合の控え。\n誰に渡すのか、名の所だけが、\n墨で塗りつぶされている。") end },
	}
	-- 木こりの家
	local HUT = CFrame.new(-Room.x * M, 0, Room.y * M) * CFrame.Angles(0, math.rad(Room.yaw), 0)
	local function hut(x: number, y: number, z: number): Vector3 return HUT * (Vector3.new(-x, z, y) * M) end
	local function inside(name: string, x: number, y: number, word: string, go: () -> (), when: (() -> boolean)?)
		local a, b = Room.at(x, y)
		table.insert(LOOK, { a, b, name, go, when, word })
	end
	local bowlP: MeshPart, boardP: BasePart?, boardAt: CFrame
	do
		local src, q = (models :: any).Bits:FindFirstChild("Bowl"), House.mesh.Bowl
		bowlP = src and src:Clone() or Instance.new("Part") :: any
		bowlP.Anchored, bowlP.CanCollide, bowlP.CanQuery, bowlP.CanTouch = true, false, false, false
		bowlP.Size = Vector3.new(q[5], q[7], q[6]) * M
		bowlP.Parent = workspace
		boardP = map:FindFirstChild("Board") :: BasePart?
		boardAt = boardP and boardP.CFrame or CFrame.new()
		local fire = Instance.new("PointLight")
		fire.Color, fire.Range, fire.Brightness, fire.Shadows = Color3.fromRGB(255, 138, 62), 26, 2.2, true
		fire.Parent = Fx.spot(hut(House.hearth[1], House.hearth[2], Room.floor + 0.62))
		st.fire = fire
		for _, l in { { 0, -3.3, 2.3, 18, 0.8 }, { 2.3, -2.5, 1.7, 9, 1.4 }, { 0, 0.4, 2.9, 26, 0.55 } } do -- 戸口から入る、青い外の光
			local g = Instance.new("PointLight")
			g.Color, g.Range, g.Brightness = Color3.fromRGB(150, 184, 200), l[4], l[5]
			g.Parent = Fx.spot(hut(l[1], l[2], l[3]))
		end
	end
	local deed: BasePart
	local function bowlTo(v: number)
		bowlP.Transparency = v == 1 and 1 or 0
		local t = House.tray[Room.seat]
		bowlP.CFrame = v == 2 and CFrame.new(hut(t[1] - 0.09, t[2] + 0.02, Room.floor + 0.165 + 0.036)) or CFrame.new(hut(Room.bowl[1], Room.bowl[2], Room.floor + 0.036))
		if boardP then boardP.CFrame = boardAt * CFrame.new(v == 2 and Vector3.new(0, 0.07, 0.95) * M or Vector3.zero) end
		deed.Transparency = v == 2 and 0 or 1
		local g = deed:FindFirstChildOfClass("PointLight")
		if g then g.Enabled = v == 2 end
	end
	st.seat = function(i: number, ok: boolean)
		local t = House.tray[i]
		bowlP.Transparency, bowlP.CFrame = 0, CFrame.new(hut(t[1] - 0.09, t[2] + 0.02, Room.floor + 0.2))
		Fx.sound("rustle", bowlP.Position, 0.8, 0.8)
		st.seatBusy = os.clock() + 1.6
		task.delay(1.5, function()
			bowlTo(State:GetAttribute("Bowl") or 0)
			if ok then
				Fx.sound("crack", boardAt.Position, 0.8, 0.8); Fx.dust(boardAt.Position, 0.5)
				Hud.say({ "家の主が座る、横座。", "六つ目の膳は、帰らない男のために、毎晩並べてあった。", "……床板が、浮いた。" })
			else
				Fx.sound("drag", nil, 0.35, 1.2)
				Hud.say({ "瞬きをした間に、椀が消えた。……元の所に、落ちている。", "ここには、もう持ち主がいる。", "何も置かれていない席を、探すのだ。" })
				st.missed = (st.missed or 0) + 1
			end
		end)
	end
	inside("欠けた椀を拾う", Room.bowl[1], Room.bowl[2], "拾う", function()
		Act:FireServer("look", "bowl"); Fx.sound("rustle", nil, 0.6)
		Hud.say({ "縁の欠けた椀。欠けは、長く使って丸くなっている。", "膳が一つだけ、椀が足りない。……誰の席だろう。" })
	end, function() return State:GetAttribute("Bowl") == 0 and os.clock() > (st.seatBusy or 0) end)
	local SEAT = { "一番奥の席", "針箱の席", "草鞋の席", "杖の席", "仕事着の席", "木馬の席" } -- どの席の前にいるのか、名でわかるように
	for i, s in House.seat do
		inside(SEAT[i] .. "を調べる", s[1], s[2], "調べる", function()
			local t = Room.seats[i]
			if State:GetAttribute("Bowl") ~= 1 then Hud.say(t) return end
			Hud.menu(SEAT[i] .. "に、椀を置くか", t[2] or t[1], { { "椀を置く", function() Act:FireServer("look", "seat" .. i) end }, { "やめておく", function() end } })
		end, function() return State:GetAttribute("Bowl") ~= 2 end)
	end
	inside("書き付けを読む", 4.0, 2.9, "読む", function()
		Act:FireServer("look", "record")
		Hud.paper("祖母　きわ\n女房　とよ\n長男　松吉\n長女　はつ\n次男　竹", "この家の者、五人。\n一番上の行だけ、墨で塗りつぶされている。\n……膳は、六つある。")
	end)
	inside("証文を読む", House.board[1], House.board[2], "読む", function()
		Act:FireServer("look", "deed")
		Hud.paper("一人を　山へ\n残る家族は　村が養う", "寄合の判が、十。\n受け取った者の名は、墨で消されている。\n紙の端に、力の入りすぎた、左手の跡。")
	end, function() return State:GetAttribute("Bowl") == 2 end)
	inside("柱の傷を調べる", 3.1, -2.1, "調べる", function()
		Act:FireServer("look", "post")
		Hud.say({ "大人の背丈の所に、斧の打ち傷。何度も、何度も、打ちつけてある。", "傷は、どれも左側が深い。", "……出ていく前の晩に、付けたのだろうか。" })
	end)
	inside("低い所の文字を読む", 1.9, -1.9, "読む", function()
		Act:FireServer("look", "name")
		Hud.paper("おとう　やすけ\nはつ　これだけ　のびた", "背比べの線の横に、子どもの字。\n大人たちは、漢字の名だけを、\n塗りつぶして回ったらしい。")
	end)
	local AXE = {
		{ "刃こぼれのない、手入れされた斧。", "柄は、右手の形に減っている" },
		{ "ほかの二本より、柄が太い。柄の端に、線が五本。", "柄は、左手の形に、深く減っている" },
		{ "柄に、村の焼き印がある。", "柄は、右手の形に減っている" },
	}
	for i, q in Room.axes do
		table.insert(LOOK, { q[1], q[2], "斧を調べる", function()
			local t = AXE[i]
			if State:GetAttribute("Step") ~= "axe" then Hud.say({ t[1], t[2] .. "。" }) return end
			Hud.menu("この斧を、抜くか", t[2], { { "抜く", function() Act:FireServer("look", "axe" .. i) end }, { "ほかを見る", function() end } })
		end })
	end
	local axeFlag = {}
	for i, q in Room.axes do axeFlag[i] = Hud.flag(Vector3.new(-q[1] * M, 1.6 * M, q[2] * M), "斧") end
	local seatFlag = Hud.flag(hut(House.seat[Room.seat][1], House.seat[Room.seat][2], Room.floor + 0.75), "椀を置く")
	local bowlFlag = Hud.flag(hut(Room.bowl[1], Room.bowl[2], Room.floor + 0.45), "欠けた椀")
	local deedFlag = Hud.flag(hut(House.board[1], House.board[2], Room.floor + 0.6), "浮いた床板")
	local hutFlag = Hud.flag(hut(0, -4.4, 2.0), "木こりの家")
	-- 段階ごとの道しるべ。手が止まっている時は、少しずつ詳しくする
	local function roomGuide(on: boolean)
		local s = State:GetAttribute("Step")
		local late = os.clock() - (st.stepAt or 0)
		local bowl = State:GetAttribute("Bowl") or 0
		hutFlag.set(on and s == "hut" and spottedFar(hut(0, 0, 0)) > 9 and "木こりの家" or nil)
		local inHut = on and s == "hut" and spottedFar(hut(0, 0, 0)) <= 9
		if bowl ~= st.bowlWas then st.bowlWas = bowl; if bowl == 1 then st.bowlAt = st.bowlAt or os.clock() end end
		local held = os.clock() - (st.bowlAt or os.clock()) + 30 * (st.missed or 0) -- 椀を拾ってから。置き間違えるほど、早く詳しくする
		seatFlag.set(inHut and bowl == 1 and held > 60 and "椀を置く" or nil)
		bowlFlag.set(inHut and bowl == 0 and (late > 45 or (st.missed or 0) > 0) and "欠けた椀" or nil)
		deedFlag.set(inHut and bowl == 2 and "浮いた床板" or nil)
		for i, f in axeFlag do f.set(on and s == "axe" and "斧" or nil) end
		if not on then return end
		if s == "hut" then
			if spottedFar(hut(0, 0, 0)) > 9 then Hud.guide("木こりの家", "西の道を、灯りの方へ")
			elseif bowl == 0 then Hud.guide("余った膳", late > 45 and "上がり口に落ちている、欠けた椀を拾う" or "家の中を調べる")
			elseif bowl == 1 then Hud.guide("余った膳", held > 60 and "囲炉裏の向こう側、印の付いた席に置く" or held > 25 and "何も置かれていない席が、一つだけある" or "席の持ち物を見て、持ち主のいない席に椀を置く")
			else Hud.guide("床の下", "浮いた床板の下を見る") end
		elseif s == "out" then Hud.guide("木こりの家", "外へ出る")
		elseif s == "axe" then Hud.guide("折れた斧", late > 90 and "左手の形に減った斧を、抜く" or string.find(State:GetAttribute("Clues") or "", "post") and "柱の傷は、左側が深い。合う斧を抜く" or "家の柱の傷に合う斧を、選ぶ")
		elseif s == "wind" then Hud.guide("薪割り場の先", "風の来る方へ")
		elseif s == "name" then Hud.guide("名寄せ", late > 200 and "木こりの弥助。寄合が差し出した。願いは、家族" or late > 90 and "柱の文字は「やすけ」。証文には、寄合の判" or "帳面を開き、三つの欄を埋める")
		elseif s == "last" then Hud.guide("切り株の広場へ", "引きずった溝をたどる") end
	end
	local TRACE = require(Shared.Trace).list
	local tflags = {}
	for i, q in TRACE do
		table.insert(LOOK, { q.x, q.y, q.name, function() Hud.say(q.say); if i == 3 then Fx.sound("leaf4", nil, 0.5, 0.8) end; Act:FireServer("look", "trace" .. i) end, "trace" })
		tflags[i] = Hud.flag(Vector3.new(-q.x * M, 1.5 * M, q.y * M), "")
	end
	for i, q in Path.marks do table.insert(LOOK, { q[1] * 0.93, -104 + (q[2] + 104) * 0.93, "竹の印を調べる", function() st.seen = st.seen or {}; st.seen[i] = true; Hud.say({ (MARK :: any)[State:GetAttribute("Mark" .. i) or "none"] }) end, "fork" }) end
	local function sheet(x: number, y: number, z: number): BasePart -- 落ちている紙。かすかに光る
		local p = Fx.spot(Vector3.new(-x * M, z * M, y * M))
		p.Size, p.Transparency, p.Color, p.CFrame = Vector3.new(1.0, 0.03, 1.4), 0, Color3.fromRGB(214, 203, 176), CFrame.new(-x * M, z * M, y * M) * CFrame.Angles(0.04, 0.6, 0.03)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 236, 196), 5, 0.6
		l.Parent = p
		return p
	end
	do
		local x, y = Room.at(4.0, 3.45)
		sheet(x, y, Room.floor + 0.72)
		x, y = Room.at(House.board[1], House.board[2])
		deed = sheet(x, y, Room.floor - 0.2)
		bowlTo(State:GetAttribute("Bowl") or 0)
		State:GetAttributeChangedSignal("Bowl"):Connect(function() if os.clock() > (st.seatBusy or 0) then task.delay(0.15, function() if os.clock() > (st.seatBusy or 0) then bowlTo(State:GetAttribute("Bowl") or 0) end end) end end)
	end
	sheet(1.3, -114.2, 0.03)
	sheet(-8.6, -61, 0.03)
	do -- 近道の立て札
		local p = Fx.spot(Vector3.new(1.9 * M, 1.05 * M, -157.5 * M))
		p.Size, p.Transparency, p.Color, p.Material, p.CFrame = Vector3.new(0.16, 1.7, 3.0), 0, Color3.fromRGB(96, 78, 60), Enum.Material.Wood, CFrame.lookAt(p.Position, Vector3.new(0, 1.05 * M, -160.5 * M)) * CFrame.Angles(0, math.pi / 2, 0)
		local leg = Fx.spot(p.Position - Vector3.new(0, 1.7, 0))
		leg.Size, leg.Transparency, leg.Color, leg.Material = Vector3.new(0.3, 3.4, 0.3), 0, Color3.fromRGB(70, 56, 44), Enum.Material.Wood
		for _, f in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = f, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 0.4
			g.Parent = p
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.Size, t.TextScaled, t.Text, t.TextColor3 = 1, UDim2.fromScale(1, 1), true, "あかおにの ひろばへ\n（ちかみち・ためし用）", Color3.fromRGB(230, 220, 196)
			t.Parent = g
		end
	end
	-- 分かれ道：灯りと目印。紙を読む → 三つの印を見比べる → 低い印の道へ
	local flags, noteFlag = {}, Hud.flag(Vector3.new(-1.3 * M, 0.9 * M, -114.2 * M), "紙")
	for i, q in Path.marks do flags[i] = Hud.flag(Vector3.new(-q[1] * M, 2.35 * M, q[2] * M), "印") end
	local TAG: any = { low = { "低い印", Color3.fromRGB(255, 214, 130) }, high = { "高い印", Color3.fromRGB(190, 196, 200) }, none = { "印なし", Color3.fromRGB(150, 156, 160) } }
	function Q.frame()
		local seen = State:GetAttribute("Traces") or ""
		for i, f in tflags do f.set(phase() == "path" and State:GetAttribute("Step") == "trace" and not string.find(seen, tostring(i)) and "調べる" or nil) end
		local on = phase() == "path" and State:GetAttribute("Step") == "fork" and not X.foe()
		roomGuide(phase() == "path" and not X.foe())
		noteFlag.set(on and not st.note and "紙" or nil)
		local n = 0
		for i, f in flags do
			local k = TAG[State:GetAttribute("Mark" .. i) or "none"] or TAG.none
			if st.seen and st.seen[i] then n += 1; f.set(on and k[1] or nil, k[2]); f.skip = not (st.hint and State:GetAttribute("Mark" .. i) == "low") else f.skip = false; f.set(on and "調べる" or nil) end
		end
		if not on then return end
		local head = "迷い竹　" .. (State:GetAttribute("Fork") or 1) .. " / 3"
		if st.hint then Hud.guide(head, "子どもが付けた「低い印」の道へ進む")
		elseif not st.note then Hud.guide(head, "落ちている紙を読む")
		elseif n < 3 then Hud.guide(head, "三本の道の、杭の印を見比べる　" .. n .. " / 3")
		else Hud.guide(head, "この紙を書いた子の、手が届く印の道へ") end
	end
	State:GetAttributeChangedSignal("Low"):Connect(function() st.seen = {} end)
	for _, l in Path.list do -- 石灯籠に火を入れる。分かれ道の三つは、遠くからも見えるよう明るく
		if l[1] == "Toro" then
			local fork = l[3] > -110 and l[3] < -90
			local q = Vector3.new(-l[2] * M, 1.33 * l[7] * M, l[3] * M)
			local f = Fx.spot(q)
			local g = Instance.new("PointLight")
			g.Color, g.Range, g.Brightness, g.Parent = Color3.fromRGB(255, 168, 84), fork and 24 or 13, fork and 2.2 or 0.9, f
			local b = Instance.new("BillboardGui")
			b.Size, b.LightInfluence, b.Brightness, b.Parent = UDim2.fromScale(fork and 5 or 3, fork and 5 or 3), 0, 1.6, f
			local i = Instance.new("ImageLabel")
			i.BackgroundTransparency, i.Size, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageColor3, i.ImageTransparency, i.Parent = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. require(Shared.Assets).img.fx_hit, Vector2.new(512, 512), Vector2.new(512, 512), Color3.fromRGB(255, 176, 92), 0.25, b
		end
	end
	Q.LOOK = LOOK
	function Q.step(s: string)
		if not STEP[s] then return end
		Hud.say(STEP[s])
		if s == "fork" then watcher() end
		if s == "last" then task.delay(3, function() Fx.sound("drag", Fx.spot(Vector3.new(0, 2, -28 * M), 9), 1, 0.9) end) end
		if s == "rain" then Fx.sound("v_karakasa", Fx.spot(Vector3.new(6 * M, 3, -60 * M), 4), 0.9, 0.7) end
	end
	function Q.warp(c: any)
			if c == "wrong" then st.hint, st.note = true, true end
			Hud.say(c == "wrong" and { "気がつくと、同じ場所に立っていた。", "……大人の印ではない。子どもが付けた、低い印だ。" } or c == "right" and ((State:GetAttribute("Fork") or 0) >= 3 and { "飯の炊ける匂いがした。", "……けれど、この森に、家の灯りは見えない。" } or { "道が、少しだけ明るくなった。", "背の低い足音が、前を駆けていった。" })
				or c == "paper" and { "霧が、止まった。", "紙の擦れる音がする。……人の形をした紙が、立っている。" } or { "斬った紙から、墨の匂いがした。", "霧が切れた。木を割る場所に出たようだ。" })
			if c == "right" then for i = 0, 6 do task.delay(3.4 + i * 0.17, function() Fx.sound("leaf" .. i % 4 + 1, Fx.spot(Vector3.new((i - 3) * 1.4 * M, 1, (-100 + i * 1.6) * M), 4), 0.55, 1.35) end) end end -- 子どもの駆ける足音
	end
	function Q.event(k: string, a: any, b: any, c: any, d: any)
		if k == "axe" then
			local q = Room.axes[a]
			local p = Vector3.new(-q[1] * M, 0.7 * M, q[2] * M)
			if b then
				Fx.sound("draw", p, 0.9, 0.7); Fx.sound("bell", nil, 0.4, 0.9)
				Hud.say({ "柄の減りに、左手が、ぴたりと収まった。", "左利きの男だ。……振るう時は、左から来る。" })
			else
				Fx.sound("drag", p, 0.6, 0.8)
				Hud.say({ "切り株は、斧を離さない。", "柱の傷は、左側が深かった。……この柄では、合わない。" })
			end
		elseif k == "seat" then st.seat(a, b) end
	end
	function Q.open()
		task.delay(4.5, function() if State:GetAttribute("Step") == "start" and phase() == "path" then Hud.say({ "灯ノ里から、歩いて半日。霧の晴れない竹林で、木こりが四人、戻らない。", "出がけに、燈は言った。", "@tomori1", "@tomori2", "懐には、茶屋のハツが持たせた団子。いつも、一人分だけ多い。" }) end end)
	end
	-- 段階ごとの、上の案内。段階を扱わなければ、消す
	function Q.head(step: string)
		if step == "trace" then
			local n = select(2, string.gsub(State:GetAttribute("Traces") or "", "%d", ""))
			if n < 3 then Hud.guide("木こりたちの跡　" .. n .. " / 3", "広場に残された物を調べる") else Hud.guide("霧の奥へ", "霧が、薄くなるのを待つ") end
		elseif step == "yard" and State:GetAttribute("Wave") == 0 then Hud.guide("薪割り場", "残された斧と、書き付けを調べる")
		elseif step == "fork" and not X.foe() then -- 案内は frame
		else Hud.guide(nil) end
	end
	function Q.tick(r: BasePart, dt: number)
		st.fire.Brightness = 2.2 + 0.5 * math.noise(os.clock() * 4, 3)
		watch(dt, r)
	end
	return Q
end
