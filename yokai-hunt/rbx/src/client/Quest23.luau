--!strict
-- 陽子編二章「十三段目」。ほこりの無い一段・裏返らない鏡・跳び箱・空いた釘・段数え・屋上の鳥居
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS, Lighting = game:GetService("ReplicatedStorage"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Dan13, Set = require(Shared.Config), require(Shared.Stage), require(Shared.Dan13) :: any, require(Shared.Set) :: any
local Props, Type = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Type")) :: any
local M = C.M
local rgb = Color3.fromRGB
local PAPER, INK, CHALK, MOON = rgb(236, 228, 208), rgb(14, 12, 14), rgb(222, 226, 214), rgb(196, 214, 236)
return function(X: any): any
	local Act, Hud, Fx, State, st, phase = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.2, tint = Color3.new(0.96, 0.98, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any): any local l = { p[1], p[2], name, go, when, word }; table.insert(Q.LOOK, l); return l end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end
	local function later(sec: number, s: string, go: () -> ()) task.delay(sec, function() if get("Step") == s and phase() == "path" then go() end end) end
	local function tip(s: string, sec: number) Hud.tip(s); task.delay(sec, function() Hud.tip("") end) end
	local function sign(p: Vector3, w: number, h: number, face: Vector3, cw: number, ch: number): any -- 壁に書いた字の板
		local o = Fx.spot(p) :: any
		o.Size, o.CFrame = Vector3.new(w, h, 0.02) * M, CFrame.lookAt(p, p + face)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.Brightness, g.Parent = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(cw, ch), 1, 1, o
		return g
	end
	local function parts(name: string): { any } -- 名の頭が合う部品
		local l = {}
		for _, o in X.map:GetChildren() do if string.sub(o.Name, 1, #name) == name and o:IsA("BasePart") then table.insert(l, o) end end
		return l
	end
	local function show(l: { any }, v: number) for _, o in l do o.Transparency = v end end

	-------------------------------------------------- 階段：ほこりの無い一段を、またぐ。踏むと、下へ戻る
	local plain, dusty = {} :: { any }, {} :: { { any } } -- ほこりの無い段・ほこりの積もった段（下から 1〜13）
	for i = 1, Dan13.n do dusty[i] = {} end
	for _, o in parts("Dan") do
		local b = Stage.data.mesh[o.Name]
		if not b then continue end
		if string.sub(o.Name, 1, 6) == "DanB23" then table.insert(plain, { o, o.Position.Y / M - b[4], b }) else
			local i = math.floor((o.Position.Z / M - b[3] - Dan13.y0) / Dan13.step + 0.5) + 1
			if dusty[i] then table.insert(dusty[i], o) end
		end
	end
	local laid = -1
	local function lay(kai: number) -- その階の、当たりの段へ動かす
		if laid == kai then return end
		laid = kai
		local a = Dan13.atari[kai + 1] or Dan13.atari[Dan13.kai]
		for i, l in dusty do show(l, i == a and 1 or 0) end
		for _, q in plain do q[1].Position = Props.at(q[3][2], Dan13.y0 + Dan13.step * (a - 1) + q[3][3], Dan13.rise * (a - 1) + q[3][4]) end
	end
	local mata, back, was = false, false, nil :: number?
	local function kai(): number return get("Kai") or 0 end
	local function onStair(y: number): boolean return get("Step") == "start" and phase() == "path" and y > Dan13.y0 - 0.55 and y < Dan13.top - 0.4 end
	local function matagu() -- 次の段を、ひとつ越える
		local r = X.root()
		if not r or mata or back then return end
		local y = r.Position.Z / M
		if not onStair(y) then return end
		mata = true
		local to = math.min(Dan13.at(y) + 2, Dan13.n + 1)
		local from, goal = r.Position, Vector3.new(r.Position.X, Dan13.rise * math.min(to, Dan13.n) * M + 2.9, Dan13.mid(to) * M)
		Fx.sound("rustle", nil, 0.4, 1.1)
		task.spawn(function()
			local t = 0
			while t < 0.46 and r.Parent do
				t += task.wait()
				local u = math.clamp(t / 0.46, 0, 1); u = u * u * (3 - 2 * u)
				r.CFrame = CFrame.new(from:Lerp(goal, u) + Vector3.new(0, math.sin(u * math.pi) * 0.14 * M, 0)) * CFrame.Angles(0, math.pi, 0)
				r.AssemblyLinearVelocity = Vector3.zero
			end
			Fx.sound("step_wood", nil, 0.5, 0.9)
			was, mata = nil, false
		end)
	end
	local function modoru(r: BasePart) -- 踏んだ。いつのまにか、階段の下にいる
		if back then return end
		back = true
		st.fumi = (st.fumi or 0) + 1
		Hud.veil(0, 0.22); Fx.sound("creak", nil, 0.7, 0.55)
		task.delay(0.35, function()
			if r.Parent and get("Step") == "start" then
				r.CFrame = CFrame.new(-pt.shita[1] * M, Stage.h(pt.shita[2]) * M + 3, pt.shita[2] * M) * CFrame.Angles(0, math.pi, 0)
				r.AssemblyLinearVelocity = Vector3.zero
			end
			task.wait(0.3)
			Hud.veil(1, 0.9); was, back = nil, false
			local k = st.fumi
			Hud.say(k == 1 and { "……あれ。わたし、いま、上ったはずなのに。", "また、階段の、下にいる。" } or k == 2 and { "また、下だ。", "どの段にも、ほこりをかぶって、足あとが付いている。……どの段にも？" } or { "ほこりの無い段が、一つだけ、ある。", "だれも、踏んだ事のない段。……あれを、またげば。" })
		end)
	end
	local over = add("次の段を、またぐ", "またぐ", { 0, -999 }, matagu, function() local r = X.root(); return r ~= nil and not mata and not back and onStair(r.Position.Z / M) end)
	add("当番の板を見る", "見る", { 1.2, pt.toban[2] }, function()
		look("toban")
		Hud.say({ "今日の当番、二年三組。「階段　十二段」。", "その下に、ぞうきんが、十二枚。一人、一段。", "……数えてみた。この階段は、十三段ある。" })
	end, step("start"))
	add("小さな鏡を見る", "見る", { -1.3, pt.kagami0[2] }, function()
		look("kagami0")
		Hud.say({ "鏡の中にも、階段が映っている。", "一、二、三……十二段。鏡の中は、十二段しか、ない。" })
	end, step("start"))
	do
		local g = sign(Props.at(pt.toban[1] - 0.035, pt.toban[2], 1.62), 1.44, 0.78, Vector3.xAxis, 720, 390)
		Type.new(g, { ruby = false, size = 62, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.20), color = CHALK, z = 2 }):set("今日の当番")
		Type.new(g, { ruby = false, size = 56, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.52), color = CHALK, z = 2 }):set("階段　　十二段")
		Type.new(g, { ruby = false, size = 56, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.80), color = CHALK, z = 2 }):set("ぞうきん　十二枚")
	end

	-------------------------------------------------- 鏡の踊り場：貼り紙の字が裏返らない一枚だけが、窓
	local KY = pt.kaga1[2] + 0 -- 鏡の面の奥行き
	local WORDS = "廊下は静かに歩く"
	local function harigami(p: Vector3, face: Vector3, flip: boolean): any
		local g = sign(p, 1.10, 0.74, face, 550, 370)
		local t = Type.new(g, { ruby = false, size = 88, wide = 400, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = rgb(40, 36, 40), ink = true, z = 2 }):set(WORDS)
		if flip then for _, o in t.f:GetDescendants() do if o:IsA("ImageLabel") then -- 鏡の中の字：一字ずつ返し、並びも逆にする
			local s = o.ImageRectSize
			if s.X > 0 then o.ImageRectOffset += Vector2.new(s.X, 0); o.ImageRectSize = Vector2.new(-s.X, s.Y); o.Position = UDim2.fromOffset(t.f.Size.X.Offset - o.Position.X.Offset, o.Position.Y.Offset) end
		end end end
		return g.Parent
	end
	harigami(Props.at(pt.hari[1], pt.hari[2] + 0.025, 1.72), Vector3.zAxis, false)
	local paper, hung = {} :: { any }, 0
	local function kakeru(k: number) -- 当たりの鏡に合わせて、貼り直す
		if hung == k or k < 1 then return end
		hung = k
		for _, o in paper do o:Destroy() end
		paper = {}
		for i = 1, 3 do paper[i] = harigami(Props.at(pt["kaga" .. i][1], KY + 2.255, 1.75), -Vector3.zAxis, i ~= k) end
	end
	for _, o in parts("Men23") do (o :: any).Transparency = 0.72 end
	for i = 1, 3 do add("鏡に、手をのばす", "ふれる", { pt["kaga" .. i][1], KY - 1.0 }, function() look("kaga" .. i) end, function() return get("Step") == "kagami" and not has("kaga") end) end
	add("貼り紙を見る", "見る", { pt.hari[1], pt.hari[2] + 1.0 }, function() look("hari"); st.hari = true; Hud.say({ "「廊下は静かに歩く」。ふつうの、貼り紙だ。", "……鏡に映れば、字は、裏返って見えるはず。" }) end, step("kagami"))
	local twin: any, film = nil, {} :: { any } -- 鏡の中の自分。動きは、一拍おくれる
	local function utsuru(r: BasePart, dt: number)
		local a = X.mine and X.mine()
		if get("Step") ~= "kagami" or not a or not a.at then if twin then twin:destroy(); twin = nil; film = {} end return end
		if not twin then twin = X.Puppet.new("hero", nil, a.skin) end
		local p = a.puppet
		if p.blade then twin:wield(p.blade) end
		table.insert(film, { os.clock(), a.at, p.name, p.time, p.speed, a.legs })
		while #film > 1 and film[2][1] < os.clock() - Dan13.OKURE do table.remove(film, 1) end
		local q = film[1]
		local c = q[2]
		local z = 2 * KY * M - c.Position.Z
		local l = c.LookVector
		local x = -r.Position.X / M
		local real = pt["kaga" .. (get("Kaga") or 1)][1]
		local hide = math.abs(-c.Position.X / M - real) < 1.35 or math.abs(x - real) < 1.0 -- 窓の向こうに、自分は映らない
		if twin.name ~= q[3] then twin:play(q[3], { from = q[4], fade = 0.1, speed = q[5] }) end
		twin:update(dt, hide and CFrame.new(0, -900, 0) or CFrame.lookAt(Vector3.new(c.Position.X, c.Position.Y, z), Vector3.new(c.Position.X + l.X, c.Position.Y, z - l.Z)), q[6])
	end

	-------------------------------------------------- 戸の前：空いた釘に、胸の名札を掛ける。下から、数える声が上ってくる
	local fuda, torii = parts("Fuda23"), parts("Torii23")
	add("名札の板を見る", "見る", { pt.ban[1] + 0.4, pt.ban[2] + 0.2 }, function()
		look("kugi"); st.kugi = true
		Hud.say({ "名札が、十二枚。釘は、十三本。", "空いた釘の下だけ、板の色が、うすい。", "長い間、ここに、だれかの札が、掛かっていた。" })
	end, function() return get("Step") == "ban" and not st.kugi end)
	add("胸の名札を、掛ける", "掛ける", { pt.ban[1] + 0.4, pt.ban[2] + 0.2 }, function() look("fuda") end, function() return get("Step") == "ban" and st.kugi == true end)
	add("屋上の戸を開ける", "開ける", { pt.to[1], pt.to[2] - 1.0 }, function() Fx.sound("creak", nil, 0.8, 0.7); look("to") end, step("kaidan"))
	add("屋上の戸を開ける", "開ける", { pt.to[1], pt.to[2] - 1.0 }, function() Fx.sound("slam", nil, 0.2, 1.6); Hud.say({ "開かない。……まだ、一人、足りないみたいに。" }) end, step("ban"))
	local koe = 0
	local function nobotte() -- 声は、上ってくる
		koe += 1
		local id = koe
		for i, s in { "……一段", "二段", "三段", "……四段" } do
			task.delay(2.2 + i * 2.1, function()
				if koe ~= id or get("Step") ~= "kaidan" then return end
				Hud.title(s, "", 1.4); Fx.sound("step_wood", nil, 0.25 + i * 0.16, 0.8); Fx.sound("bell", nil, 0.06 + i * 0.04, 0.5)
			end)
		end
	end

	-------------------------------------------------- 段数え：数える声と、光る段
	local call = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.17), Size = UDim2.fromOffset(Hud.px(170), Hud.px(64)), BackgroundTransparency = 1, Visible = false }, Hud.gui)
	Hud.pic("band", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.2, ZIndex = 2 }, call)
	local word = Type.new(call, { ruby = false, size = Hud.px(42), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.48), color = PAPER, z = 4 })
	local said, glow = 0, {} :: { any }
	local function kazoe(dt: number)
		local boss: any = nil
		if get("Step") == "boss" then for _, m in X.Mobs.list do if m.kind == "dankazoe" and m.alive then boss = m end end end
		local n = boss and boss.plan and boss.plan.clip == "kazoe" and Dan13.lit(boss.e) or 0
		call.Visible = n > 0
		if boss and #glow == 0 then
			for i = 1, Dan13.n do
				local o = Fx.spot(Vector3.zero) :: any
				o.Material, o.Color, o.Size, o.Transparency = Enum.Material.Neon, MOON, Vector3.new(Dan13.ita[i][1] * 0.94, 0.02, Dan13.ITA[2] * 0.9) * M, 1
				glow[i] = { o, 0 }
			end
		elseif not boss and #glow > 0 then for _, q in glow do q[1]:Destroy() end; glow = {} end
		for i, q in glow do -- 数えた段は、うすく残る。いまの段だけが、強く光る
			local want = i == n and 1 or i < n and 0.32 or 0
			q[2] += (want - q[2]) * math.min(1, dt * (want > q[2] and 26 or 7))
			q[1].Transparency = 1 - q[2] * 0.82
			if q[2] > 0.01 and boss.p then q[1].CFrame = boss.p:at("Dan" .. i) * CFrame.Angles(Dan13.ita[i][2], 0, 0) * CFrame.new(0, (Dan13.ITA[1] + 0.02) * M, 0) else q[1].CFrame = CFrame.new(0, -900, 0) end
		end
		if n == 0 then said = 0 return end
		if n == said then return end
		said = n
		local v = Dan13.koe(n, boss.o:GetAttribute("Uso") == true, boss.plan.id)
		word:set(Dan13.kazu[v])
		word:color(v >= 13 and rgb(255, 196, 170) or PAPER)
		Fx.sound("step_wood", nil, 0.9, 0.75 + v * 0.03); Fx.sound("bell", nil, 0.10, 0.5 + v * 0.02)
	end
	local asked = 0
	local function kotae() -- 「十二」で止まる。答えるか、黙って終わらせるか。もらえる物は、同じ
		if get("Step") ~= "kotae" or (get("Kotae") or 0) ~= 0 then asked = 0; return end
		if asked == 0 then asked = os.clock() + 7.5 end
		if os.clock() < asked or Hud.choosing() then return end
		asked = os.clock() + 1.5
		Hud.menu("「……十二」", "一人、足りない。声は、待っている", {
			{ "「十三」と、答える", function() look("jusan") end },
			{ "黙って、刀を下ろす", function() look("kiru") end },
		})
	end
	local ita: any = nil -- 残った、一枚の板
	local function nokoru()
		local on = get("Step") == "ita" or get("Step") == "nagame" and not st.hirotta
		if on and not ita then
			ita = Fx.spot(Props.at(pt.dan[1], pt.dan[2], 0.05)) :: any
			ita.Material, ita.Color, ita.Transparency, ita.Size = Enum.Material.WoodPlanks, rgb(92, 74, 58), 0, Vector3.new(1.05, 0.05, 0.34) * M
			ita.CFrame = CFrame.new(ita.Position) * CFrame.Angles(0, 0.35, 0)
			local g = Instance.new("PointLight"); g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = MOON, 9, 0.9, false, ita
		elseif not on and ita then ita:Destroy(); ita = nil end
	end
	add("残った板を拾う", "拾う", { pt.dan[1], pt.dan[2] - 0.8 }, function() look("ita") end, function() return get("Step") == "ita" and not has("ita") end)
	local saku = add("手すりの前に立つ", "見る", { 0, pt.nagame[2] - 1.2 }, function() look("nagame") end, step("nagame"))
	flag("dan", { 0, -201.2 }, 1.6); flag("toban", { 1.5, pt.toban[2] }, 2.2); flag("hari", pt.hari, 2.4); flag("ban", { pt.ban[1], pt.ban[2] + 0.8 }, 2.3); flag("to", { 0, pt.to[2] }, 2.3)
	flag("okujo", pt.dan, 2.4); flag("ita", pt.dan, 0.8); flag("nagame", { 0, pt.nagame[2] }, 2.2)

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		rouka = { "二階の、廊下だ。やっと、上れた。", "……ぱた、ぱた。片方だけの足音が、走ってくる。" },
		kagami = { "上履きは、左と右が揃うと、静かになった。", "おどり場に、大きな鏡が、三枚。……廊下は、ここで、終わっている。" },
		tobi = { "鏡じゃ、なかった。向こう側の、廊下だった。", "体育の、用具置き場。……跳び箱の段が、ひとりでに、鳴っている。" },
		ban = { "跳び箱は、ただの跳び箱に、戻った。", "奥の階段を上ると、屋上の戸があった。横に、名札を掛ける板。" },
		ita = { "階段は、ばらばらの板に、戻っていった。", "一枚だけ、古い板が、残っている。" },
		nagame = { "霧の上に、月が出ている。", "ここからなら、家が、見えるかもしれない。" },
	}
	function Q.step(s: string)
		if STEP[s] then Hud.say(STEP[s]) end
		if s == "rouka" then later(9, "rouka", function() tip("左の上履きと、右の上履きを、続けて祓うと揃う", 6) end)
		elseif s == "tobi" then later(14, "tobi", function() tip("飛ばした段が床に残ったら、かさね直す前に、二つとも斬る", 7) end)
		elseif s == "ban" then st.kugi = has("kugi")
		elseif s == "boss" then
			koe += 1
			later(8, "boss", function() tip("数え始めたら、いま光っている段を斬る。数え直しになる", 7) end)
		end
	end
	function Q.warp(c: any)
		was = nil
		if c == "shita" then lay(kai()); Fx.sound("step_wood", nil, 0.5, 0.8) elseif c == "okujo" then Fx.sound("wind_low", nil, 0.5, 0.8) else Fx.sound("step_wood", nil, 0.4, 0.9) end
	end
	local function soba(uid: any): any for _, m in X.Mobs.list do if m.id == uid then return m end end return nil end
	function Q.event(k: string, a: any, b: any)
		if k == "y2_kai" then
			if a < Dan13.kai then later(1.4, "start", function() Hud.say(a == 1 and { "上れた。……でも、また、同じ階段だ。", "ほこりの無い段の、場所が、ちがう。" } or { "もう一つ、上まで来た。", "また、場所が、ちがう。……あと少し。" }) end) end
		elseif k == "y2_soroi" then
			Hud.title("揃った", "", 1.4); Fx.sound("step_wood", nil, 1, 1.2); Fx.sound("suzu", nil, 0.3, 0.9); Fx.chill(a + Vector3.new(0, 1, 0), 1.4)
		elseif k == "y2_kaga" then
			if a then
				Hud.say({ "手が、通った。……硝子も、何も、無い。", "これは、鏡じゃ、ない。" }); Fx.sound("creak", nil, 0.5, 1.2)
				task.delay(1.5, function() Hud.veil(0, 0.8) end)
			else
				Fx.hit(0.4); Fx.sound("suzu", nil, 0.5, 0.5); Hud.flash(rgb(180, 200, 220), 0.3)
				Hud.say(b >= 2 and { "つめたい。……鏡の中のわたしは、まだ、手をのばす前だ。", "映った字は、裏返る。……裏返っていない字が、どこかに、ないか。" } or { "つめたい硝子だ。通れない。", "……鏡の中のわたしが、少しおくれて、手をのばした。" })
			end
		elseif k == "y2_dan" then tip("段が、二つ、飛んだ。……かさね直す前に、斬る", 3.5); Fx.sound("slam", nil, 0.4, 1.2)
		elseif k == "y2_kiru" then Fx.sound("crack", nil, 0.6, 1.1); if b > 0 then tip("あと、一つ", 2) end
		elseif k == "y2_kuzure" then
			Hud.title("崩れた", "", 1.4); Fx.hit(0.8); Fx.sound("slam", nil, 0.7, 0.9); tip("いまだ、斬り込め", 3)
			local m = soba(a); if m then Fx.dust(m.cf.Position, 2) end
		elseif k == "y2_tsumu" then tip(b >= 2 and "七段まで、かさね直した。……上から、来る" or "一段、足りない。低い所から、落ちてくる", 3); Fx.sound("creak", nil, 0.7, 0.8)
		elseif k == "y2_fuda" then
			show(fuda, 0)
			Fx.sound("block", nil, 0.3, 1.6)
			Hud.say({ "「陽」。……わたしの札が、ぴたりと、合った。", "鍵の、外れる音がした。", "……下の階から、声が、上ってくる。" })
			nobotte()
		elseif k == "y2_uso" then later(2, "boss", function() tip("声が、数を飛ばし始めた。光った段の数だけが、本当", 6) end)
		elseif k == "y2_tomaru" then
			call.Visible = false; Hud.title("数え直し", "", 1.4); Fx.hit(0.8); Fx.sound("slam", nil, 0.6, 0.9); Fx.sound("bell", nil, 0.3, 0.7); tip("いまだ、斬り込め", 3)
		elseif k == "y2_juni" then
			Hud.say({ "体の板が、かたかたと、鳴っている。", "「……十一。……十二」", "「……十一。……十二」", "何度も、数え直している。……一人、足りないから。" })
		elseif k == "y2_kotae" then
			Hud.menu(nil)
			if a then Hud.title("十三", "", 1.8); Fx.sound("bell", nil, 0.7, 1.25); Hud.say({ "「……十三。わたしで、十三」。", "声が、いっせいに、ほっと、息をついた。" })
			else Fx.sound("swing_heavy", nil, 0.7, 0.9); Hud.say({ "刀を、静かに、下ろした。", "声が、止んだ。" }) end
		elseif k == "y2_ita" then
			st.hirotta = true
			Hud.say({ "裏に、彫った名が、二つ。", "一つは、墨で、消えている。……もう一つは、「陽」。", "学校より、ずっと古い木だ。どうして、わたしの字が、ここに。" })
		elseif k == "y2_torii" then
			Hud.say({ "町に、灯りが、一つも無い。", "家のほうも……暗い。", "校庭の隅に、見た事のない、古い鳥居が、立っている。", "その下から、途切れ途切れに、ピアノの音がした。" }, nil, function(i: number)
				if i == 3 then show(torii, 0); Fx.sound("wind_low", nil, 0.5, 0.6)
				elseif i == 4 then for j, v in { 1.5, 1.68, 1.89, 1.5, 1.26 } do task.delay(j * 0.62, function() Fx.sound("suzu", nil, 0.16, v) end) end end
			end)
		end
	end
	function Q.open() later(4.5, "start", function() Hud.say({ "だれかを、呼んでいた気がする。……名前が、出てこない。", "「屋上の戸は、夜だけ、開いています」。放送は、そう言った。", "屋上なら、霧の上に、出られるかもしれない。" }) end) end
	function Q.win() Hud.say({ "あの鳥居を、わたしは、知っている気がする。" }); task.wait(5) end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		local s = get("Step")
		if phase() == "path" and not X.foe() then
			if s == "start" then on.dan = "上の階へ"; if not has("toban") then on.toban = "当番の板" end
			elseif s == "kagami" and not has("kaga") and not st.hari then on.hari = "貼り紙"
			elseif s == "ban" then on.ban = "名札の板"
			elseif s == "kaidan" then on.to = "屋上"
			elseif s == "last" then on.okujo = "屋上の、真ん中"
			elseif s == "ita" and not has("ita") then on.ita = "古い板"
			elseif s == "nagame" then on.nagame = "手すり" end
		end
		for k, f in flags do f.set(on[k]) end
		kotae()
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("十三段目", (st.fumi or 0) >= 3 and "ほこりの無い段の、手前でまたぐ" or has("toban") and "一段多いのは、どの段か" or late > 40 and "壁の、当番の板を見る" or "階段を上る")
		elseif s == "kagami" and not has("kaga") then Hud.guide("三枚の鏡", late > 70 and "字が裏返っていない鏡へ、手をのばす" or st.hari and "鏡に映った、貼り紙の字を見る" or "貼り紙と、三枚の鏡を見る")
		elseif s == "ban" then Hud.guide("空いた釘", st.kugi and "空いた釘に、胸の名札を掛ける" or "名札の板を見る")
		elseif s == "kaidan" then Hud.guide("屋上の戸", "戸を開けて、屋上へ出る")
		elseif s == "last" then Hud.guide("屋上", "真ん中へ進む")
		elseif s == "ita" and not has("ita") then Hud.guide("屋上", "残った板を拾う")
		elseif s == "nagame" then Hud.guide("屋上", "手すりの前から、町を見る")
		else Hud.guide(nil) end
	end

	-------------------------------------------------- 空気：校舎の中は、夜。屋上は、霧の上の月明かり
	local out = Set.air[23]
	local MOOD = {
		naka = { rgb(44, 46, 54), rgb(42, 46, 56), rgb(84, 90, 102), rgb(38, 42, 52), 0.16, Color3.new(0.96, 0.98, 1) },
		kagami = { rgb(42, 48, 58), rgb(42, 50, 62), rgb(80, 92, 108), rgb(36, 44, 56), 0.20, Color3.new(0.93, 0.98, 1) },
		soto = { out[6], out[7], out[2], out[3], 0.26, Color3.new(0.93, 0.97, 1) },
	} :: { [string]: any }
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local zone = ""
	local function kuuki(y: number)
		local z = y > 100 and "soto" or y > -145 and y < -125 and "kagami" or "naka"
		if z ~= zone then
			zone = z
			local m = MOOD[z]
			Lighting.Ambient, Lighting.OutdoorAmbient = m[1], m[2]
			if air then air.Color, air.Decay = m[3], m[4] end
			Q.air, Q.tint = m[5], m[6]
		end
	end
	local wind = Fx.sound("wind_low", nil, 0.03, 0.8, true)
	local pass, sent = 8, 0
	function Q.tick(r: BasePart, dt: number)
		local x, y, s = -r.Position.X / M, r.Position.Z / M, get("Step")
		kuuki(y)
		lay(s == "start" and kai() or laid < 0 and 0 or laid)
		kakeru(get("Kaga") or 0)
		if s == "start" and not mata and not back then
			over[1], over[2] = x + (x > 0 and -1 or 1), y
			if was and y < -190 and Dan13.fumu(kai(), was, y) then modoru(r)
			elseif y > Dan13.top + 0.05 and y < -190 and os.clock() - sent > 2 then sent = os.clock(); look("koeru") end
			was = y
		else over[2] = -999; if s ~= "start" then was = nil end end
		saku[1] = math.clamp(x, -9, 9)
		utsuru(r, dt)
		nokoru()
		kazoe(dt)
		wind.Volume = zone == "soto" and 0.14 or 0.03
		pass -= dt
		if pass <= 0 and not X.foe() and (s == "start" or s == "ban") then -- だれもいない階で、足音だけがする
			pass = 8 + math.random() * 8
			for i = 0, 4 do task.delay(i * 0.38, function() Fx.sound("step_wood", r.Position + Vector3.new(3, 12, (i - 2) * 4), 0.3, 1.0) end) end
		end
	end
	function Q.reset()
		st.fumi, st.kugi, st.hari, st.hirotta, said, asked, was, laid, sent = 0, false, false, false, 0, 0, nil, -1, 0
		koe += 1
		show(fuda, has("fuda") and 0 or 1); show(torii, 1)
		if twin then twin:destroy(); twin = nil; film = {} end
	end
	show(fuda, 1); show(torii, 1)
	Props.lights()
	return Q
end
