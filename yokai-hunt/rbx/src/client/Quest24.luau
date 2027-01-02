--!strict
-- 陽子編三章「弾く人のいない曲」。床の譜面・拍子を刻む箱・すり減った鍵・夜鳴き・最後の一節・鳴る電話
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS, Lighting = game:GetService("ReplicatedStorage"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Kyoku, Set = require(Shared.Config), require(Shared.Stage), require(Shared.Kyoku) :: any, require(Shared.Set) :: any
local Assets = require(Shared.Assets) :: any
local Props, Type = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Type")) :: any
local M = C.M
local rgb = Color3.fromRGB
local PAPER, INK, MOON, LAMP = rgb(236, 228, 208), rgb(14, 12, 14), rgb(176, 208, 244), rgb(255, 214, 150)
return function(X: any): any
	local Act, Hud, Fx, State, st, phase = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.2, tint = Color3.new(0.95, 0.98, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any): any local l = { p[1], p[2], name, go, when, word }; table.insert(Q.LOOK, l); return l end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end
	local function later(sec: number, s: string, go: () -> ()) task.delay(sec, function() if get("Step") == s and phase() == "path" then go() end end) end
	local function tip(s: string, sec: number) Hud.tip(s); task.delay(sec, function() Hud.tip("") end) end
	local function parts(name: string): { any } -- 名の頭が合う部品
		local l = {}
		for _, o in X.map:GetChildren() do if string.sub(o.Name, 1, #name) == name and o:IsA("BasePart") then table.insert(l, o) end end
		return l
	end
	local function show(l: { any }, v: number) for _, o in l do o.Transparency = v end end
	local function kumi(name: string): { any } -- 置いた物ごとに、部品をまとめる。{ 軸の位置, { { 部品, 元の置き方 } } }
		local l = {}
		for _, q in Stage.data.list do if q[1] == name then table.insert(l, { Props.at(q[2], q[3], q[4]), {}, q }) end end
		for _, o in parts(name) do
			local best, bd = nil, 1e9
			for _, q in l do local d = (q[1] - o.Position).Magnitude; if d < bd then best, bd = q, d end end
			if best then table.insert(best[2], { o, o.CFrame }) end
		end
		return l
	end
	local function oku(q: any, cf: CFrame) -- 軸のまわりに動かす
		local p = CFrame.new(q[1])
		for _, w in q[2] do w[1].CFrame = p * cf * p:Inverse() * w[2] end
	end

	-------------------------------------------------- 音：ピアノの一音を、高さを変えて鳴らす
	local PF = Assets.snd.pf and "pf" or "suzu"
	local function hiku(k: number, vol: number?, at: any?) if k > 0 then Fx.sound(PF, at, (vol or 0.5) * (PF == "pf" and 1 or 0.4), Kyoku.TAKASA[k]) end end
	local uta = 0
	local function nagasu(list: { any }, haku: number, vol: number, at: any?, n: number?) -- 曲を流す。次の曲が始まると、止まる
		uta += 1
		local id = uta
		task.spawn(function()
			for i, q in list do
				if uta ~= id or n and i > n then return end
				hiku(q[1], vol, at)
				task.wait(q[2] * haku)
			end
		end)
	end
	local KOKA = {} :: { any }
	for _, k in Kyoku.KOKA do table.insert(KOKA, { k, 1 }) end

	-------------------------------------------------- 渡り廊下：床の譜面の丸と、同じ列の板だけを踏む
	local maru, drawn = {} :: { any }, ""
	local function kaku(fu: string) -- 譜面を書く。線は床板の五列と同じ並び、丸は一段に一つ
		if fu == drawn or #fu < 11 then return end
		drawn = fu
		for _, o in maru do o:Destroy() end
		maru = {}
		local function bar(x: number, y: number, w: number, d: number, z: number)
			local o = Fx.spot(Props.at(x, y, Stage.h(y) + z)) :: any
			o.Material, o.Color, o.Transparency, o.Size = Enum.Material.SmoothPlastic, INK, 0, Vector3.new(w * M, 0.02, d * M)
			table.insert(maru, o)
		end
		for g = 1, 2 do
			local p = pt["fumen" .. g]
			for i = 1, 5 do bar(Kyoku.x(i), p[2], 0.022, 1.96, 0.082) end
			for r = 1, Kyoku.N do
				local m = Kyoku.maru(fu, (g - 1) * Kyoku.N + r)
				local y = p[2] + (r - 3) * 0.40
				local o = Fx.spot(Props.at(Kyoku.x(m), y, Stage.h(y) + 0.090)) :: any
				o.Shape, o.Material, o.Color, o.Transparency = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, INK, 0
				o.Size = Vector3.new(0.05, 0.30 * M, 0.30 * M)
				o.CFrame = CFrame.new(o.Position) * CFrame.Angles(0, 0, math.pi / 2)
				table.insert(maru, o)
				bar(Kyoku.x(m) + 0.26, y + 0.135, 0.26, 0.022, 0.086) -- 旗の棒
			end
		end
	end
	local glow = {} :: { any } -- 踏んだ板の光
	local function hikaru(p: Vector3, size: Vector3, c: Color3, sec: number)
		local o = Fx.spot(p, sec + 0.1) :: any
		o.Material, o.Color, o.Size, o.Transparency = Enum.Material.Neon, c, size, 0.35
		table.insert(glow, { o, os.clock(), sec })
	end
	local fumi, back, sent, oto = 0, false, 0, 0 -- 渡れた段の数・戻されている間・知らせた時・前の段
	local function modoru(r: BasePart) -- ちがう板。霧が濃くなり、その組の手前へ戻る
		if back then return end
		back = true
		st.ochi = (st.ochi or 0) + 1
		Hud.veil(0, 0.25); Fx.sound("creak", nil, 0.8, 0.5); hiku(1, 0.5); hiku(2, 0.5)
		local two = (r.Position.Z / M) > Kyoku.SPAN[2]
		task.delay(0.38, function()
			if r.Parent and get("Step") == "start" then
				local p = two and pt.naka or pt.iriguchi
				r.CFrame = CFrame.new(Props.at(p[1], p[2], Stage.h(p[2])) + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.pi, 0)
				r.AssemblyLinearVelocity = Vector3.zero
			end
			fumi, oto = two and Kyoku.N or 0, 0
			task.wait(0.3)
			Hud.veil(1, 0.9); back = false
			local k = st.ochi
			Hud.say(k == 1 and { "……霧で、足もとが、見えなくなった。", "気がつくと、板の手前に、戻っている。" } or k == 2 and { "また、ちがう音。……ちがう板、なんだ。", "床板は、横に、五枚。……五本の、線。" } or { "床の譜面の丸を、上から順に、見ればいい。", "丸と同じ列の板が、つぎに踏む板。" })
		end)
	end
	local function wataru(r: BasePart, x: number, y: number)
		if back then return end
		local ok, d = Kyoku.fumu(get("Fu") or "", x, y)
		if d > 0 and ok < 0 then modoru(r) return end
		if d > 0 and d ~= oto then
			oto = d
			if d > fumi then fumi = d end
			hiku(Kyoku.maru(get("Fu"), d), 0.55, r.Position)
			hikaru(Props.at(Kyoku.x(Kyoku.maru(get("Fu"), d)), Kyoku.RET[d], Stage.h(y) + 0.06), Vector3.new(0.76 * M, 0.03, 1.46 * M), MOON, 1.1)
		elseif y < Kyoku.SPAN[1] - 0.6 then oto, fumi = 0, 0 end
		if y > Kyoku.SPAN[4] and os.clock() - sent > 2 then sent = os.clock(); look("watatta") end
	end
	add("床の譜面を見る", "見る", { 0, pt.fumen1[2] - 1.2 }, function()
		st.fumen = true
		Hud.say({ "破れた譜面が、床に、広がっている。五本の線に、丸が五つ。", "……その先の床板も、横に、五枚ずつ。", "手前の丸から順に、同じ列の板を、踏んで行く？" })
	end, function() return get("Step") == "start" and not st.fumen end)

	-------------------------------------------------- 控えの間：盤と同じ速さの箱だけを、残す
	local hako, ban = kumi("Furi24"), kumi("Ban24")
	local doL, doR = kumi("DoL24"), kumi("DoR24")
	table.sort(hako, function(a: any, b: any) return a[3][2] < b[3][2] end)
	local sway, aki, kata = { 0, 0, 0 }, 0, { 0, 0, 0 }
	local function tomeru(i: number): boolean return string.sub(get("Tome") or "000", i, i) == "1" end
	local function kizamu(dt: number, near: boolean)
		if not near then return end
		local t, ok = os.clock(), get("Hyo") or 1
		if ban[1] then oku(ban[1], CFrame.Angles(0, -(t / Kyoku.BAN) * 2 * math.pi, 0)) end
		local open = 0
		for i, q in hako do
			local stop = tomeru(i) or get("Step") ~= "hikae" and get("Do") ~= true
			local want = stop and 0 or Kyoku.furi(i, ok, t)
			sway[i] += (want - sway[i]) * math.min(1, dt * (stop and 5 or 30))
			oku(q, CFrame.Angles(0, 0, sway[i] * 0.46))
			local k = sway[i] > 0 and 1 or -1
			if not stop and k ~= kata[i] then kata[i] = k; Fx.sound("step_wood", q[1], 0.28, 1.5 + i * 0.25) end
			if not stop then open += math.abs(sway[i]) / 3 end
		end
		local want = get("Do") == true and 1 or get("Step") == "hikae" and open * 0.34 or get("Step") == "oomushi" and 0 or 0
		aki += (want - aki) * math.min(1, dt * (get("Do") == true and 2.2 or 9))
		if doL[1] then oku(doL[1], CFrame.new(1.02 * M * aki, 0, 0)) end
		if doR[1] then oku(doR[1], CFrame.new(-1.02 * M * aki, 0, 0)) end
	end
	for i = 1, 3 do
		local p = { pt["hako" .. i][1], pt["hako" .. i][2] - 1.0 }
		add("箱の針を、止める", "止める", p, function() look("hako" .. i) end, function() return get("Step") == "hikae" and get("Do") ~= true and not tomeru(i) end)
		add("箱の針を、動かす", "動かす", p, function() look("hako" .. i) end, function() return get("Step") == "hikae" and get("Do") ~= true and tomeru(i) end)
	end
	add("回る盤を見る", "見る", { pt.ban[1] + 1.1, pt.ban[2] }, function()
		look("ban"); st.ban = true
		Hud.say({ "古い、音の出る箱。針は、上がったまま。", "それなのに、盤だけが、同じ速さで、回り続けている。", "白い印が、ひと回りする間に……一度だけ、行って、戻る針。" })
	end, step("hikae"))
	add("壁の時計を見る", "見る", { pt.tokei[1], pt.tokei[2] - 1.0 }, function()
		look("tokei")
		Hud.say({ "止まっている。四時、四十四分。", "この部屋の速さを、時計に聞いても、だめみたい。" })
	end, function() return get("Step") == "hikae" and not has("tokei") end)

	-------------------------------------------------- 音楽室：へこみの深い順に、鍵を弾く（画面いっぱいの鍵盤）
	local px = Hud.px
	local shade = Hud.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 40, Active = true }, Hud.gui)
	Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = rgb(10, 10, 12), BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 40 }, shade) -- 切り欠きの横まで覆い、目あてや字幕と重ねない
	local box = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(px(560), px(210)), BackgroundColor3 = rgb(30, 20, 18), BorderSizePixel = 0, ZIndex = 41 }, shade)
	Hud.make("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, px(12)), BackgroundColor3 = rgb(112, 30, 34), BorderSizePixel = 0, ZIndex = 46 }, box) -- 赤い布
	local head = Type.new(shade, { ruby = false, size = px(22), anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.56, -px(168)), color = PAPER, z = 44 })
	local says = Type.new(shade, { ruby = false, size = px(17), anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.56, -px(132)), color = rgb(206, 200, 186), z = 44 })
	local keys, hiita, naranai = {} :: { any }, 0, false
	local WHITE, W = 11, 560 / 11
	local IS = { [2] = 1, [4] = 2, [6] = 3, [8] = 4, [10] = 5 } -- 白い鍵の何枚目が、すり減った鍵か（左から一〜五）
	local function shut() shade.Visible = false; Hud.kagi = false end
	local function say(s: string) says:set(s) end
	local function osu(k: number, from: number?) -- k: すり減った鍵の番号。0 は、ふつうの鍵
		if not Hud.kagi then return end
		local o = k > 0 and keys[k]
		if o then
			local y = o.y
			o.f.Position = UDim2.fromOffset(o.x, y + px(7))
			task.delay(0.16, function() o.f.Position = UDim2.fromOffset(o.x, y) end)
		end
		if naranai then
			if from ~= WHITE then hiku(math.max(k, 1), 0.3) return end
			Fx.sound("step_wood", nil, 0.5, 0.7); say("……音が、鳴らない"); naranai = false
			task.delay(1.1, function() shut(); look("hiita") end)
			return
		end
		if k == 0 then Fx.sound("step_wood", nil, 0.35, 1.1); say("くぐもった音。ここは、あまり弾かれていない"); hiita = 0; return end
		hiku(k, 0.7)
		if Kyoku.JUN[hiita + 1] == k then
			hiita += 1
			if hiita >= 5 then
				naranai = true
				say("知らない曲なのに、指が、続きを知っている。……つぎは、右はしの鍵")
				keys.last.BackgroundColor3 = LAMP
			else say(hiita == 1 and "やさしい音だ" or hiita == 2 and "……この曲、校歌じゃ、ない" or hiita == 3 and "どこかで、聞いた" or "あと、一つ") end
		else
			st.chigau = (st.chigau or 0) + 1
			hiita = Kyoku.JUN[1] == k and 1 or 0
			say(st.chigau >= 4 and "いちばん深くへこんだ鍵から、浅いほうへ、順に" or st.chigau >= 2 and "へこみの深さが、一つずつ、ちがう" or "ちがう気がする。はじめから")
		end
	end
	for i = 1, WHITE do
		local k = IS[i] or 0
		local d = k > 0 and Kyoku.fukasa[k] or 0
		local f = Hud.make("TextButton", { Position = UDim2.fromOffset(px(W * (i - 1)) + 1, px(12 + d * 22)), Size = UDim2.fromOffset(px(W) - 2, px(190)), BackgroundColor3 = k > 0 and rgb(214 - math.floor(d * 26), 198 - math.floor(d * 34), 160 - math.floor(d * 40)) or rgb(226, 216, 190), BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 42 }, box)
		if k > 0 then -- へこみ：深いほど、大きく、濃い
			local h = px(34 + d * 92)
			local w = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -px(12)), Size = UDim2.new(0.78, 0, 0, h), BackgroundColor3 = rgb(92, 70, 52), BackgroundTransparency = 0.72 - d * 0.42, BorderSizePixel = 0, ZIndex = 43 }, f)
			local r = Instance.new("UICorner"); r.CornerRadius = UDim.new(0.4, 0); r.Parent = w
			keys[k] = { f = f, x = px(W * (i - 1)) + 1, y = px(12 + d * 22) }
		end
		if i == WHITE then keys.last = f end
		f.Activated:Connect(function() osu(k, i) end)
	end
	for _, i in { 1, 2, 4, 5, 6, 8, 9 } do -- 黒い鍵は、一つもすり減っていない
		Hud.make("Frame", { Position = UDim2.fromOffset(px(W * i - W * 0.29), px(12)), Size = UDim2.fromOffset(px(W * 0.58), px(92)), BackgroundColor3 = rgb(18, 16, 18), BorderSizePixel = 0, ZIndex = 45 }, box)
	end
	local yameru = Hud.make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.56, px(120)), Size = UDim2.fromOffset(px(150), px(42)), BackgroundColor3 = INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, Text = "", ZIndex = 44 }, shade)
	Type.new(yameru, { ruby = false, size = px(17), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 45 }):set("手を離す")
	yameru.Activated:Connect(shut)
	function Hud.kagiPick(i: number) if naranai then osu(0, WHITE) elseif i >= 1 and i <= 5 then osu(i, 0) else shut() end end
	local function suwaru()
		hiita, naranai = 0, false
		keys.last.BackgroundColor3 = rgb(226, 216, 190)
		head:set("すり減った鍵"); say("白い鍵が五つ、深さをちがえて、へこんでいる")
		shade.Visible, Hud.kagi = true, true
		Fx.sound("creak", nil, 0.4, 1.3)
	end
	add("譜面を見る", "見る", { pt.piano[1] - 1.0, pt.piano[2] - 0.9 }, function()
		look("gakufu"); st.gakufu = true
		Hud.say({ "譜面は、校歌。……でも、へんだ。", "校歌なら、左はしの鍵も、真ん中の鍵も、同じように、へこむはず。", "この鍵盤は、別の曲で、すり減っている。" })
	end, function() return get("Step") == "piano" and not st.gakufu end)
	add("鍵に、指を置く", "弾く", { pt.piano[1], pt.piano[2] - 0.9 }, suwaru, function() return get("Step") == "piano" and st.gakufu == true end)

	-------------------------------------------------- 夜鳴き：床に残った五つの鍵
	local piano, yuka = parts("Piano24"), kumi("Kagi24")
	for _, o in parts("IsuP24") do table.insert(piano, o) end
	table.sort(yuka, function(a: any, b: any) return a[3][2] < b[3][2] end) -- 左から一〜五
	local rows = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(50)), Size = UDim2.fromOffset(px(150), px(20)), BackgroundTransparency = 1, Visible = false }, Hud.gui)
	local dots = {} :: { any }
	for i = 1, 5 do
		local o = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px(13), px(13)), BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 4 }, rows)
		local r = Instance.new("UICorner"); r.CornerRadius = UDim.new(1, 0); r.Parent = o
		dots[i] = o
	end
	local plate, moved, nudge = {} :: { any }, 0, 0
	local function kagi(now: number)
		local s = get("Step")
		local on = s == "boss" or s == "kotae"
		for i, q in yuka do
			for _, w in q[2] do w[1].Transparency = on and 0 or 1; w[1].CFrame = w[2] * CFrame.new(0, -Kyoku.fukasa[i] * 0.13 * M, 0) end
		end
		local boss: any = nil
		if s == "boss" then for _, m in X.Mobs.list do if m.kind == "yopiano" and m.alive then boss = m end end end
		if boss and #plate == 0 and #yuka == 5 then for i, q in yuka do
			local b = q[2][1] and q[2][1][1] or { CFrame = CFrame.new(q[1]), Position = q[1] }
			local o = Fx.spot(b.Position) :: any
			o.Material, o.Transparency, o.Size = Enum.Material.Neon, 1, Vector3.new(0.60 * M, 0.03, 1.5 * M)
			o.CFrame = CFrame.new(q[1].X, q[1].Y + (0.19 - Kyoku.fukasa[i] * 0.13) * M, q[1].Z) * b.CFrame.Rotation
			plate[i] = o
		end elseif not boss and #plate > 0 then for _, o in plate do o:Destroy() end; plate = {} end
		local n, k = get("Uta") or 0, get("Kai") or 0
		local sing = (get("UtaTo") or 0) > workspace:GetServerTimeNow()
		local long = Kyoku.nagasa(k)
		rows.Visible = boss ~= nil
		for i, o in dots do
			o.Visible = i <= (sing and Kyoku.nagasa(math.max(0, k - 1)) or long)
			o.Position = UDim2.new(0.5, (i - (long + 1) / 2) * px(24), 0.5, 0)
			o.BackgroundColor3 = (sing or i <= n) and LAMP or rgb(70, 70, 78)
		end
		if not boss then moved = now return end
		if n ~= nudge then nudge, moved = n, now end
		if sing then moved = now end
		local help = (st.hazure or 0) >= 2 or now - moved > 11 -- 迷っていたら、つぎの鍵が光る
		for i, o in plate do
			local lit = table.find(Kyoku.JUN, i) :: number
			local past, nxt = lit <= n, lit == n + 1
			o.Color = (sing or past) and LAMP or MOON
			local want = sing and 0.35 or past and 0.4 or nxt and help and 0.45 + math.sin(now * 6) * 0.25 or 1
			o.Transparency += (want - o.Transparency) * 0.2
		end
	end
	local asked = 0
	local function kotae() -- 最後の一節の手前で、止まる。もらえる物は、同じ
		if get("Step") ~= "kotae" or (get("Kotae") or 0) ~= 0 then asked = 0; return end
		if asked == 0 then asked = os.clock() + 7.5 end
		if os.clock() < asked or Hud.choosing() then return end
		asked = os.clock() + 1.5
		Hud.menu("……同じ所で、止まる", "最後の一節を、思い出せない", {
			{ "続きを、歌う", function() look("utau") end },
			{ "黙って、蓋を閉じる", function() look("tojiru") end },
		})
	end
	local kami: any = nil -- 古い紙
	local function nokoru()
		local on = get("Step") == "kami"
		if on and not kami then
			kami = Fx.spot(Props.at(pt.dan[1], pt.dan[2], Stage.h(pt.dan[2]) + 0.03)) :: any
			kami.Material, kami.Color, kami.Transparency, kami.Size = Enum.Material.Fabric, rgb(206, 188, 148), 0, Vector3.new(0.50, 0.012, 0.36) * M
			kami.CFrame = CFrame.new(kami.Position) * CFrame.Angles(0, 0.4, 0)
			local g = Instance.new("PointLight"); g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = MOON, 9, 1.0, false, kami
		elseif not on and kami then kami:Destroy(); kami = nil end
	end
	add("古い紙を拾う", "拾う", { pt.dan[1], pt.dan[2] - 0.8 }, function() look("kami") end, function() return get("Step") == "kami" and not has("uta") end)
	add("戸の奥を、のぞく", "のぞく", { pt.sho[1], pt.sho[2] }, function() look("sho") end, step("kaeri"))
	flag("iri", pt.fumen1, 1.2); flag("oku", pt.oku, 2.2); flag("ban", pt.ban, 2.0); flag("piano", pt.piano, 2.3); flag("dan", pt.dan, 0.9); flag("sho", { pt.sho[1] + 0.6, pt.sho[2] }, 2.2)
	for i = 1, 3 do flag("hako" .. i, pt["hako" .. i], 2.3) end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		rouka = { "戸の向こうは、校舎の奥の、廊下だった。", "……音符が、床を、走っている。" },
		hikae = { "音楽室の、控えの間。古い楽器が、布をかぶっている。", "三つの箱が、ばらばらの速さで、かち、かち、と鳴る。", "奥の戸が、その音に合わせて、開いたり、閉じたりしている。" },
		oomushi = { "拍が、一つに、揃った。", "……天井から、長い、長い曲が、下りてくる。" },
		piano = { "音楽室だ。段の上に、古いピアノが、一つ。", "蓋が開いている。……弾く人は、いない。" },
		kami = { "ピアノは、もう、鳴らない。", "床に、古い紙が、一枚、落ちている。" },
		kaeri = { "奥の、職員室の戸に、灯りが、ついている。", "……さっきまで、真っ暗だった。" },
	}
	local akari = parts("Akari24")
	function Q.step(s: string)
		if STEP[s] then Hud.say(STEP[s]) end
		if s ~= "piano" then shut() end
		show(akari, (s == "kaeri" or s == "hiku") and 0 or 1)
		show(piano, (s == "boss" or s == "kotae") and 1 or 0)
		if s == "rouka" then later(9, "rouka", function() tip("先頭の虫を祓うと、後ろの虫が、つまずく", 6) end)
		elseif s == "oomushi" then later(8, "oomushi", function() tip("両はしから、順に祓う。真ん中を斬ると、二つに分かれて怒る", 7) end)
		elseif s == "boss" then st.hazure = 0; later(7, "boss", function() tip("床の五つの鍵を、さっき弾いた順に踏む。唄が流れると、足が止まる", 8) end) end
	end
	function Q.warp(_: any) oto, fumi = 0, 0; Fx.sound("step_wood", nil, 0.4, 0.9) end
	local function soba(uid: any): any for _, m in X.Mobs.list do if m.id == uid then return m end end return nil end
	local function denwa(n: number) for i = 0, n - 1 do task.delay(i * 2.4, function() for j = 0, 9 do task.delay(j * 0.085, function() Fx.sound("suzu", nil, 0.30, 1.7 + (j % 2) * 0.1) end) end end) end end
	function Q.event(k: string, a: any, b: any)
		if k == "y3_tsumazuku" then Hud.title("列が崩れた", "", 1.2); Fx.sound("step_wood", nil, 0.9, 0.9); Fx.dust(a, 1.2)
		elseif k == "y3_futatsu" then Hud.title("二つに、分かれた", "", 1.4); Fx.sound("crack", nil, 0.7, 1.0); Fx.hit(0.5); tip("どちらも、はしから祓う", 3)
		elseif k == "y3_hako" then Fx.sound("step_wood", nil, 0.6, b and 0.7 or 1.3)
		elseif k == "y3_chigau" then
			Fx.sound("creak", nil, 0.6, 0.7)
			Hud.say(a >= 2 and { "また、三つとも、動き出した。", "盤の白い印が、ひと回りする間に、ちょうど一度、行って戻る箱。……それだけを、残す。" } or { "戸は、閉じたまま。……三つとも、また、動き出した。", "残す箱が、ちがうんだ。" })
		elseif k == "y3_hiraku" then
			Hud.title("拍が、揃った", "", 1.6); Fx.sound("suzu", nil, 0.4, 0.9); Fx.sound("creak", nil, 0.7, 0.9)
			Hud.say({ "盤と、箱が、同じ速さになった。", "戸が、開いたまま、止まった。" })
		elseif k == "y3_futa" then
			Fx.sound("slam", nil, 0.9, 0.8); Fx.hit(0.5)
			Hud.say({ "蓋が、ひとりでに、閉まった。", "ピアノの脚が、床を、けった。……立ち上がる。" })
		elseif k == "y3_kagi" then
			if b then hiku(a, 0.8) else
				st.hazure = (st.hazure or 0) + 1
				Fx.sound("step_wood", nil, 0.5, 0.7)
				tip(get("Togire") and "ちがう鍵。途切れた所から、もう一度" or "ちがう鍵。へこみの深い鍵から、もう一度", 2.5)
			end
		elseif k == "y3_uta" then
			st.hazure = 0
			Hud.title("唄が、流れた", "", 1.5); tip("いまだ、斬り込め", 3); Fx.hit(0.5)
			nagasu(Kyoku.UTA, math.clamp((b or 6) / 14, 0.3, 0.6), 0.55)
			local m = soba(a); if m then Fx.chill(m.cf.Position + Vector3.new(0, 3, 0), 2) end
		elseif k == "y3_togire" then
			uta += 1
			Fx.sound("slam", nil, 0.5, 1.1); Fx.sound("roar_yanushi", nil, 0.5, 0.7); Hud.flash(rgb(180, 200, 230), 0.3)
			Hud.title("曲が、途切れた", "", 1.6)
			tip("三つ目の鍵から、続きを踏む", 5)
		elseif k == "y3_tomaru" then
			rows.Visible = false
			nagasu(Kyoku.UTA, 0.5, 0.45, nil, 5); task.delay(4.6, function() if get("Step") == "kotae" then nagasu(Kyoku.UTA, 0.55, 0.4, nil, 5) end end)
			Hud.say({ "ピアノの獣は、座りこんで、同じ所を、弾いている。", "……最後の一節の、手前で、止まる。", "また、初めから。……また、止まる。" })
		elseif k == "y3_kotae" then
			Hud.menu(nil)
			if a then
				nagasu(Kyoku.UTA, 0.42, 0.6)
				Hud.say({ "知らないはずの言葉が、口から、こぼれた。", "ピアノが、そっと、ついて来る。", "最後まで、弾けた。……長い息のような音が、一つ、消えた。" })
			else
				uta += 1
				Hud.say({ "蓋に、手を置いて、そっと閉じた。", "「……もう、いいよ。わたしが、覚えておく」" }); task.delay(1.6, function() Fx.sound("step_wood", nil, 0.5, 0.6) end)
			end
		elseif k == "y3_kami" then
			local yuki = table.find(string.split(tostring(game:GetService("Players").LocalPlayer:GetAttribute("Cleared") or ""), ","), "futarizen") ~= nil
			Hud.say({ "子守唄の、言葉が書いてある。", "「沈み沼にて、六郎太の里の者より聞く」。……百年も、前の日付。", "名を呼ぶ所だけ、音が、抜けている。", yuki and "……沼の底で、だれかが歌っていた唄。あの人がした事は、消えて、いなかった。" or "だれかが、だれかのために、書き残した唄だ。" })
		elseif k == "y3_denwa" then
			denwa(3)
			Hud.say({ "だれも、いない。机の上で、電話が、鳴っている。", "線は……どこにも、つながっていない。", "「……もしもし？」" }, nil, function(i: number) if i == 3 then Hud.veil(0, 2.5) end end)
		end
	end
	function Q.open()
		later(4.5, "start", function() Hud.say({ "ピアノが、鳴っている。……校歌だ。", "いつも、同じ所で、止まる。", "そして、少し待って……知らない曲に、変わる。" }) end)
		later(2, "start", function() nagasu(KOKA, 0.62, 0.25) end)
		later(13, "start", function() nagasu(Kyoku.UTA, 0.6, 0.2, nil, 9) end)
	end
	function Q.win() Hud.say({ "受話器の向こうで、だれかが、あの唄を、歌っていた。" }); task.wait(5) end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		local s = get("Step")
		if phase() == "path" and not X.foe() and not Hud.kagi then
			if s == "start" then if st.fumen or fumi > 0 then on.oku = "奥の戸" else on.iri = "床の譜面" end
			elseif s == "hikae" and get("Do") ~= true then
				if not st.ban then on.ban = "回る盤" else for i = 1, 3 do on["hako" .. i] = tomeru(i) and "止めた" or "動いている" end end
			elseif s == "piano" then on.piano = st.gakufu and "すり減った鍵" or "譜面"
			elseif s == "kami" and not has("uta") then on.dan = "古い紙"
			elseif s == "kaeri" then on.sho = "灯りのついた戸" end
		end
		for k, f in flags do f.set(on[k]) end
		kotae()
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("渡り廊下", (st.ochi or 0) >= 2 and "譜面の丸と同じ列の板を、手前から順に踏む" or (st.fumen or late > 40) and "丸と同じ列の板だけを踏んで、渡る" or "床に落ちた譜面を見る")
		elseif s == "hikae" and get("Do") ~= true then Hud.guide("止まらない拍子", (st.ban or late > 60) and "盤と同じ速さの箱だけを残し、ほかの二つを止める" or "一つだけ、変わらない速さの物を探す")
		elseif s == "piano" then Hud.guide("すり減った鍵", st.gakufu and "へこみの深い鍵から順に、五つ弾く" or "譜面を見る")
		elseif s == "kami" then Hud.guide("音楽室", "古い紙を拾う")
		elseif s == "kaeri" then Hud.guide("奥の廊下", "灯りのついた戸を、のぞく")
		else Hud.guide(nil) end
	end

	-------------------------------------------------- 空気：校庭と渡り廊下は、霧の夜。中は、月明かりと豆電球
	local out = Set.air[24]
	local MOOD = {
		naka = { rgb(46, 48, 56), rgb(44, 48, 58), rgb(84, 90, 102), rgb(38, 42, 52), 0.16, Color3.new(0.96, 0.98, 1) },
		oto = { rgb(44, 50, 62), rgb(44, 52, 66), rgb(82, 94, 112), rgb(38, 46, 58), 0.14, Color3.new(0.94, 0.98, 1) },
		soto = { out[6], out[7], out[2], out[3], 0.28, Color3.new(0.93, 0.97, 1) },
	} :: { [string]: any }
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local zone = ""
	local function kuuki(y: number)
		local z = y > 100 and "soto" or y > -80 and "oto" or "naka"
		if z ~= zone then
			zone = z
			local m = MOOD[z]
			Lighting.Ambient, Lighting.OutdoorAmbient = m[1], m[2]
			if air then air.Color, air.Decay = m[3], m[4] end
			Q.air, Q.tint = m[5], m[6]
		end
		if z == "soto" then Q.air = MOOD.soto[5] + math.min(st.ochi or 0, 4) * 0.035 end -- まちがえるほど、霧が濃くなる
	end
	local wind = Fx.sound("wind_low", nil, 0.03, 0.8, true)
	local pass = 24
	function Q.tick(r: BasePart, dt: number)
		local x, y, s = -r.Position.X / M, r.Position.Z / M, get("Step")
		local now = os.clock()
		kuuki(y)
		kaku(get("Fu") or "")
		if s == "start" then wataru(r, x, y) end
		kizamu(dt, y > -115 and y < -85)
		kagi(now)
		nokoru()
		for i = #glow, 1, -1 do
			local q = glow[i]
			local u = (now - q[2]) / q[3]
			if u >= 1 then table.remove(glow, i) else q[1].Transparency = 0.35 + u * 0.65 end
		end
		if Hud.kagi and (s ~= "piano" or (Vector3.new(-pt.piano[1] * M, r.Position.Y, pt.piano[2] * M) - r.Position).Magnitude > 5 * M) then shut() end
		wind.Volume = zone == "soto" and 0.12 or 0.03
		pass -= dt
		if pass <= 0 and not X.foe() and (s == "start" or s == "hikae") then pass = 26 + math.random() * 14; nagasu(KOKA, 0.62, 0.16) end
	end
	function Q.reset()
		st.ochi, st.fumen, st.ban, st.gakufu, st.chigau, st.hazure, asked, sent, fumi, oto, back = 0, false, false, false, 0, 0, 0, 0, 0, 0, false
		st.ban, st.gakufu = has("ban"), has("gakufu")
		uta += 1
		shut()
		show(akari, 1); show(piano, 0)
	end
	show(akari, 1)
	Props.lights()
	return Q
end
