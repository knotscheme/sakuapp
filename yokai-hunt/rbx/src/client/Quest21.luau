--!strict
-- 陽子編一章「席のない教室」。名の無い下駄箱・床の濃い所・写っていない人・下校の鐘・点呼・帰り道・江戸の霧
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS, Lighting, UIS = game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Kosha, Set = require(Shared.Config), require(Shared.Stage), require(Shared.Kosha) :: any, require(Shared.Set) :: any
local Props, Utsushi, Type = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Utsushi")) :: any, require(script.Parent:WaitForChild("Type")) :: any
local M = C.M
local rgb = Color3.fromRGB
local PAPER, INK, RED = rgb(236, 228, 208), rgb(14, 12, 14), rgb(150, 30, 20)
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.2, tint = Color3.new(1, 0.98, 0.94) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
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

	-------------------------------------------------- 無い席：廊下に出された机。抱えて運び、床の濃い所へ戻す
	local desk = {} :: { any }
	do
		local c = Props.at(pt.hami[1], pt.hami[2], 0)
		for _, o in X.map:GetChildren() do
			local n = o.Name
			if (string.sub(n, 1, 7) == "Tsuku21" or string.sub(n, 1, 5) == "Isu21") and o:IsA("BasePart") and ((o.Position - c) * Vector3.new(1, 0, 1)).Magnitude < 1.0 * M then table.insert(desk, { o, CFrame.new(c):ToObjectSpace(o.CFrame) }) end
		end
	end
	local HOME, SEAT = CFrame.new(Props.at(pt.hami[1], pt.hami[2], 0)), CFrame.new(Props.at(Kosha.seats[1][1], Kosha.seats[1][2], 0))
	local put = nil :: CFrame?
	local function tsukue(r: BasePart)
		local cf = get("Motsu") == "1" and CFrame.new(r.Position.X, r.Position.Y - 2.8 + 0.42 * M, r.Position.Z) * r.CFrame.Rotation * CFrame.new(0, 0, -0.72 * M) or has("seki") and SEAT or HOME
		if put == cf then return end
		put = cf
		for _, q in desk do q[1].CFrame = cf * q[2] end
	end
	local CARRY = function() return get("Step") == "seki" and get("Motsu") == "1" end
	add("自分の下駄箱を探す", "見る", { -3.9, -148.9 }, function()
		look("geta")
		Hud.say({ "「はしもと」「はせべ」「はたの」……。", "「はやせ」が、無い。昨日まで、ここに、わたしの上履きがあったのに。", "先生が、すぐ横を、通り過ぎた。……ぶつかっても、振り向かなかった。" })
	end, step("start"))
	add("自分の席を探す", "見る", { 1.7, -116.4 }, function() st.saw = true; Hud.say({ "窓ぎわの、前から三番目。……机が、無い。", "そこだけ、はじめから、誰も座っていなかったみたいに。" }) end, function() return get("Step") == "seki" and get("Motsu") ~= "1" and not st.saw end)
	add("床を見る", "見る", { Kosha.seats[1][1], Kosha.seats[1][2] }, function() st.floor = true; Hud.say({ "床板が、四角く、そこだけ色が濃い。", "まわりは、日に焼けて、白くなっている。" }) end, function() return get("Step") == "seki" and get("Motsu") ~= "1" end)
	for i, q in Kosha.seats do add("机を、ここに置く", "置く", q, function() look("seki" .. i) end, CARRY) end
	add("廊下へ出る", "開ける", { pt.kyosi[1] + 0.5, pt.kyosi[2] }, function() Fx.sound("creak", nil, 0.5, 1.2); look("to") end, step("seki", "deru"))
	add("教室へ戻る", "開ける", { 1.1, -94.9 }, function() Fx.sound("creak", nil, 0.5, 1.2); look("modoru") end, step("seki"))
	add("廊下の机を、抱える", "抱える", { pt.hami[1] - 0.4, pt.hami[2] }, function() Fx.sound("creak", nil, 0.6, 0.8); look("hami") end, function() return get("Step") == "seki" and get("Motsu") ~= "1" end)
	add("写真室の戸を開ける", "開ける", { 0, -62.6 }, function() Fx.sound("creak", nil, 0.7, 0.9); look("shitsu") end, step("shitsu"))

	-------------------------------------------------- 写真室：白い幕の前で、集合写真を見る
	add("集合写真を見る", "見る", { pt.kao[1], pt.kao[2] - 1.0 }, function() Utsushi.open() end, function() return get("Step") == "shashin" and not has("utsu") end)
	add("吊るされた写真を見る", "見る", { -1.2, -45.4 }, function() Hud.say({ "どの写真も、灰色だ。人の形の所だけ、ぼんやりと、白い。" }) end, step("shashin"))
	Utsushi.send = function(s: string) look("utsu:" .. s) end

	-------------------------------------------------- 放送室：暦・時間割・鐘
	do
		local back = pt.kane[2]
		local g = sign(Props.at(-0.65, back - 0.03, 1.80), 0.54, 0.40, -Vector3.zAxis, 270, 200)
		Type.new(g, { ruby = false, size = 130, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = rgb(40, 52, 96), z = 2 }):set("土")
		local b = sign(Props.at(2.1, back - 0.06, 1.66), 1.22, 0.86, -Vector3.zAxis, 610, 430)
		for i, d in { "月", "火", "水", "木", "金", "土" } do
			for k = 0, 6 do
				local s = k == 0 and d or (i < 6 and k <= 6 or k <= Kosha.bells) and ({ "国", "数", "理", "社", "英", "体", "音" })[(i * 3 + k * 2) % 7 + 1] or ""
				if s ~= "" then Type.new(b, { ruby = false, size = k == 0 and 40 or 32, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(62 + (i - 1) * 97, 34 + k * 61), color = rgb(222, 226, 214), z = 2 }):set(s) end
			end
		end
	end
	add("暦を見る", "見る", { -0.9, pt.kane[2] - 1.0 }, function() look("koyomi"); Hud.say({ "今日の頁が、めくられたまま、止まっている。", "土曜だ。" }) end, step("hoso"))
	add("時間割を見る", "見る", { 2.0, pt.kane[2] - 1.0 }, function() look("jikan"); Hud.say({ "月曜から金曜までは、下の段まで、字が詰まっている。", "土曜の列だけ、途中から、何も書かれていない。" }) end, step("hoso"))
	add("鐘の紐を引く", "鳴らす", { pt.kane[1], pt.kane[2] - 0.9 }, function() look("kane") end, function() return get("Step") == "hoso" and not has("kane") and (get("Wave") or 0) == 0 end)

	-------------------------------------------------- 帰り道・祠・江戸の霧
	add("戸を叩く", "叩く", pt.haha, function() Fx.sound("step_wood", nil, 1, 1.3); look("haha") end, function() return get("Step") == "ie" and not has("haha") end)
	local function henji()
		Hud.menu("霧の中から、声がする", "「……ようこ」。寂しそうな、声だ", {
			{ "返事をする", function() if get("Step") == "hokora" then look("henji") end end },
			{ "返事をしない", function()
				st.muda = (st.muda or 0) + 1
				Hud.say((st.muda or 0) >= 2 and { "……返事をしたら、いけない。知っている。", "でも、いま、わたしの名前を知っているのは、この声だけだ。" } or { "自分の名を呼ばれても、返事をしては、いけない。", "「……ようこ」。声は、待っている。" })
			end },
		})
	end
	add("祠の前に立つ", "聞く", { pt.hokora[1] + 0.4, pt.hokora[2] }, henji, function() return get("Step") == "hokora" and not has("henji") end)
	add("倒れている人に、声をかける", "話す", { pt.taore[1], pt.taore[2] - 1.0 }, function() look("taore") end, step("edo"))
	local lying: any = nil
	local function taore(dt: number)
		local s = get("Step")
		if s ~= "edo" and s ~= "hiku" then if lying then lying:destroy(); lying = nil end return end
		if not lying and X.models:FindFirstChild("hero") then lying = X.Puppet.new("hero"); lying:play("fallen", { fade = 0 }) end
		if lying then lying:update(dt, CFrame.new(Props.at(pt.taore[1], pt.taore[2], Stage.h(pt.taore[2]))) * CFrame.Angles(0, 0.6, 0)) end
	end
	-- 母：戸を開けて出て来て、わが子を、知らない子として見る。戸が閉まり、灯りが消える
	local kaa: any, kaaOn, slide, want = nil, 0, 0, 0
	local door = {} :: { any }
	for _, o in X.map:GetChildren() do if string.sub(o.Name, 1, 6) == "IeTo21" and o:IsA("BasePart") then table.insert(door, { o, o.CFrame }) end end
	local lamp: any = nil
	local function kaasan(dt: number)
		local s = get("Step")
		if s ~= "ie" and s ~= "hokora" then
			if kaa then kaa:destroy(); kaa = nil end
			if lamp then lamp.Parent:Destroy(); lamp = nil end
			kaaOn, want = 0, 0
		end
		if slide ~= want then -- 戸は、本人から見て右へ、滑る
			slide = slide < want and math.min(want, slide + dt / 1.05) or math.max(want, slide - dt / 1.25)
			local u = slide * slide * (3 - 2 * slide)
			for _, q in door do q[1].CFrame = q[2] + Props.at(0, 1.27 * u, 0) - Props.at(0, 0, 0) end
			if slide == 0 and kaa then kaa:destroy(); kaa = nil end
		end
		if lamp then lamp.Brightness += ((kaaOn < 7 and slide * 1.5 or 0) - lamp.Brightness) * math.min(1, dt * 5) end
		if kaa then
			if (kaa.name == "to" or kaa.name == "dochira" or kaa.name == "bow") and kaa.time * 30 >= kaa.clip.n - 1 then kaa:play("idle", { fade = 0.3 }) end
			kaa:update(dt, CFrame.new(Props.at(pt.kaasan[1], pt.kaasan[2], 0.2)) * CFrame.Angles(0, math.pi / 2, 0))
		end
	end
	local function kaaLine(i: number)
		kaaOn = i
		if i == 1 then
			if not kaa and X.models:FindFirstChild("haha") then kaa = X.Puppet.new("haha"); kaa:play("idle", { fade = 0 }) end
			if not lamp then
				local p = Fx.spot(Props.at(pt.kaasan[1] + 0.3, pt.kaasan[2], 2.35)); lamp = Instance.new("PointLight")
				lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = rgb(255, 196, 128), 7 * M, 0, false, p
			end
		elseif i == 2 then
			if kaa then kaa:play("to", { fade = 0.2 }) end
			task.delay(kaa and 0.85 or 0, function() if kaaOn == 2 or kaaOn == 3 then want = 1; Fx.sound("creak", nil, 0.5, 1.1) end end)
		elseif i == 3 then want = 1; if kaa then kaa:play("dochira", { fade = 0.35 }) end
		elseif i == 5 then if kaa then kaa:play("bow", { fade = 0.35, speed = 1.15 }) end
		elseif i == 6 then want = 0; if kaa then kaa:play("yobikake", { fade = 0.35, from = 0.5, speed = 1.3 }) end; Fx.sound("creak", nil, 0.5, 0.95)
		elseif i == 7 then want = 0; Fx.sound("slam", nil, 0.18, 1.5) end
	end
	flag("geta", { -5.0, -148.9 }, 2.0); flag("oku", { 0, -145 }, 2.1); flag("to", { pt.kyosi[1] + 1.0, pt.kyosi[2] }, 2.1); flag("modoru", { 1.8, -94.9 }, 2.1); flag("hami", pt.hami, 1.3); flag("shitsu", { 0, -61.4 }, 2.0)
	flag("kao", pt.kao, 2.4); flag("koyomi", { -0.65, pt.kane[2] }, 2.2); flag("jikan", { 2.1, pt.kane[2] }, 2.3); flag("kane", pt.kane, 2.0); flag("haha", pt.haha, 2.2); flag("hokora", { pt.hokora[1] - 1.0, pt.hokora[2] }, 2.0); flag("taore", pt.taore, 1.0); flag("butai", pt.tenko, 2.4)

	-------------------------------------------------- 点呼：名が一字ずつ現れる。返事の札
	local call = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.17), Size = UDim2.fromOffset(Hud.px(360), Hud.px(64)), BackgroundTransparency = 1, Visible = false }, Hud.gui)
	local band = Hud.pic("band", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.2, ZIndex = 2 }, call)
	local word = Type.new(call, { ruby = false, size = Hud.px(38), font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.48), color = PAPER, z = 4 })
	local hai = Hud.make("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -Hud.px(74)), Size = UDim2.fromOffset(Hud.px(150), Hud.px(50)), BackgroundColor3 = rgb(62, 46, 32), BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 3 }, Hud.gui)
	Hud.make("Frame", { Position = UDim2.new(0, 0, 1, -Hud.px(3)), Size = UDim2.new(1, 0, 0, Hud.px(3)), BackgroundColor3 = rgb(150, 118, 70), BorderSizePixel = 0, ZIndex = 4 }, hai)
	Type.new(hai, { ruby = false, size = Hud.px(21), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.47), color = PAPER, z = 5 }):set((Hud.touch and "" or "1　") .. "返事をする")
	local pressed, shown = 0, ""
	local function answer()
		if not hai.Visible or Hud.choosing() or os.clock() - pressed < 0.6 then return end
		pressed = os.clock()
		look("hai")
	end
	hai.Activated:Connect(answer)
	UIS.InputBegan:Connect(function(i: InputObject, used: boolean) if not used and i.KeyCode == Enum.KeyCode.One then answer() end end)
	local function yobu()
		local name = get("Yobu") or ""
		local on = phase() == "path" and get("Step") == "boss" and name ~= ""
		call.Visible, hai.Visible = on, on and not Hud.choosing()
		if not on then shown = "" return end
		local k = math.clamp(math.floor((now() - (get("YobuAt") or 0)) / Kosha.CHAR) + 1, 1, utf8.len(name) or 1)
		local s = string.sub(name, 1, (utf8.offset(name, k + 1) or #name + 1) - 1)
		if s == shown then return end
		shown = s
		word:set(s); word:color(name == Kosha.near and rgb(255, 224, 184) or PAPER)
		band.ImageTransparency = 0.2
		Fx.sound("bell", nil, 0.22, name == Kosha.near and 1.5 or 0.55 + k * 0.05)
	end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		seki = { "二年三組。わたしの、教室。", "みんなの机は、ある。……わたしの席だけが、無い。" },
		rouka = { "引き出しの中に、集合写真が一枚。裏に「二年三組　全員」。", "写っているのは、椅子だけだ。", "……廊下で、机の脚が、床を引っかいた。" },
		shitsu = { "動かなくなった机が、ただの机に、戻っていく。", "廊下の先で、写真室の戸が、少しだけ、開いた。" },
		shashin = { "赤い灯り。薬の匂い。", "幕の前なら、この写真も、よく見えそうだ。" },
		kage = { "わたしの顔だけが、墨になった。", "廊下に、出た。……床の影が、一つ、多い。" },
		hoso = { "写真機は、ただの写真機に、戻った。", "学校から、出よう。……戸が、開かない。まだ、授業中だから。", "下校の鐘が鳴れば、開くはずだ。" },
		kane = { "鐘が、多い。……まだ、授業が、続いている。" },
		last = { "鐘が、鳴り終わった。講堂を抜ければ、外へ出られる。", "舞台の前で、紙が、ひとりでに、めくれている。" },
		ie = { "外は、霧だ。町が、見えない。", "家の灯りだけが、ついている。" },
		hokora = { "お母さんは、わたしを、知らなかった。", "道の先に、小さな祠がある。……誰かが、呼んでいる。" },
		edo = { "霧が、竹の匂いに、変わった。", "知らない道だ。……誰か、倒れている。" },
	}
	function Q.step(s: string)
		if STEP[s] then Hud.say(STEP[s]) end
		if s ~= "shashin" and s ~= "hoso" then Utsushi.close() end
		if s == "rouka" then later(4, "rouka", function() tip("背中の竹刀袋が、重くなった。……中身が、刀に、変わっている", 5) end)
		elseif s == "boss" then
			later(6, "boss", function() tip("人の名を呼んだら、返事をする。呼ばれた名は、静まる", 6) end)
			later(16, "boss", function() tip("「はやせ」……わたしの名には、返事をしてはいけない", 6) end)
		elseif s == "shizu" then Hud.say({ "電灯が、ゆっくりと、うつむいた。", "「……ぜんいん、出席」。" }) end
	end
	function Q.warp(c: any) if c == "kodo" or c == "ie" then Fx.sound("wind_low", nil, 0.4, 0.7) elseif c == "edo" then Fx.wail(0.4, true) else Fx.sound("step_wood", nil, 0.4, 0.9) end end
	local rung = 0
	function Q.event(k: string, a: any, b: any)
		if k == "y1_seki" then
			Fx.sound("slam", nil, 0.3, 1.4)
			if a then st.saw, st.floor = true, true; Hud.say({ "机の脚が、床の濃い所に、ぴたりと、合った。", "ここだ。わたしは、ここに、いた。", "引き出しが、ひとりでに、開いた。……写真が、入っている。" })
			else Hud.say(b >= 2 and { "手を離すと、机は、いつの間にか、廊下に戻っていた。", "床の色は……日に焼けていない所が、どこかに、あるはずだ。" } or { "手を離すと、机は、いつの間にか、廊下に戻っていた。", "ここでは、ない。" }) end
		elseif k == "y1_utsu" then
			if a then Utsushi.found(); Fx.wail(0.3, true); task.delay(4.4, Utsushi.close) else Utsushi.miss(b) end
		elseif k == "y1_kane" then
			if a > 0 then rung = os.clock(); Fx.sound("bell", nil, 0.9, 1.25); Hud.title(({ "一つ", "二つ", "三つ", "四つ", "五つ" })[a] or "", "", 0.9)
			elseif a == 0 then Hud.say(b >= 2 and { "鐘の音は、足りないまま、消えた。", "今日は、土曜。……土曜は、何時間目まで、あった？" } or { "鐘の音は、途中で、消えた。……戸は、開かない。" })
			else Hud.say({ "四つ。土曜は、四時間目まで。", "どこかで、鍵の、外れる音がした。" }); Fx.sound("creak", nil, 0.7, 0.8) end
		elseif k == "y1_hai" then
			if a then
				Hud.title("はい", "「" .. b .. "」の声が、静まった", 1.8); Fx.sound("y1_hai", nil, 0.8, 1); Hud.flash(PAPER, 0.25)
				later(0.9, "boss", function() tip("いまだ、斬り込め", 3) end)
			else
				Hud.title("はい", "", 1.0); Hud.flash(RED, 0.4); Fx.sound("bell", nil, 0.8, 0.4); Fx.hit(1)
				tip(b == Kosha.near and "お母さんの声に、似ていた。……でも、ちがう" or "自分の名に、返事をしてしまった", 4)
			end
		elseif k == "y1_kiku" then
			if a then tip("……返事は、しない", 2.5) else Hud.title("", "", 0.1); tip("「" .. b .. "」は、欠席になった", 3) end
		elseif k == "y1_shizu" then Fx.sound("bell", nil, 0.7, 1.25)
			local r = X.root(); if r then Fx.papers(r.Position + Vector3.new(0, 4, 0), 40) end
		elseif k == "y1_haha" then
			Hud.say({ "硝子の向こうに、影が立った。", "戸が、開いた。……お母さんだ。", "「……はい。どちらさま、ですか」", "「お母さん、わたし。陽子」", "「……うちに、娘は、おりませんけれど」", "閉まる戸の向こうで、その手が、少しだけ、伸びかけた。", "灯りが、消えた。" }, nil, kaaLine)
		elseif k == "y1_henji" then
			Hud.menu(nil); Fx.wail(0.7)
			Hud.say({ "「……はい」。", "返事をしたら、霧が、いちどに、寄せてきた。" }); task.delay(3.2, function() Hud.veil(0, 1.2) end)
		elseif k == "y1_na" then
			Hud.say({ "白い着物の人だ。笠の下の顔は、見えない。", "「あの……大丈夫ですか。わたし、陽子。はやせ、ようこ。……あなたは？」", "その人は、名を、言った。", "……墨の落ちる音がして、そこだけ、聞こえなかった。", "「もう一度。……もう一度、言って」" })
			task.delay(11, function() Fx.sound("splash", nil, 0.5, 0.5); Fx.wail(0.3, true) end)
		end
	end
	function Q.open() later(4.5, "start", function() Hud.say({ "昭和四十年、秋。土曜の、夕方。", "昇降口に、わたしの名前が、無い。" }) end) end
	function Q.win() Hud.say({ "霧が、二人の間を、流れていく。", "伸ばした手は、届かなかった。" }); task.wait(6.5) end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		local s = get("Step")
		if phase() == "path" and not X.foe() then
			local r = X.root()
			local inRoom = r and r.Position.Z < -106 * M
			if s == "start" then if has("geta") then on.oku = "教室へ" else on.geta = "下駄箱" end
			elseif s == "seki" then
				if get("Motsu") == "1" then if not inRoom then on.modoru = "教室" end
				elseif inRoom then on.to = "廊下" else on.hami = "机" end
			elseif s == "deru" then on.to = "廊下"
			elseif s == "shitsu" then on.shitsu = "写真室"
			elseif s == "shashin" and not has("utsu") then on.kao = "写真"
			elseif s == "hoso" and not has("kane") then on.kane = "鐘"; if not has("koyomi") then on.koyomi = "暦" end; if not has("jikan") then on.jikan = "時間割" end
			elseif s == "last" then on.butai = "舞台"
			elseif s == "ie" and not has("haha") then on.haha = "家"
			elseif s == "hokora" and not has("henji") then on.hokora = "祠"
			elseif s == "edo" then on.taore = "人影" end
		end
		for k, f in flags do f.set(on[k]) end
		yobu()
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("昇降口", has("geta") and "奥の廊下から、教室へ" or "自分の下駄箱を探す")
		elseif s == "seki" then Hud.guide("ない席", get("Motsu") == "1" and (late > 100 and "床板の、色の濃い所に置く" or "机を、元あった所へ戻す") or late > 60 and "廊下に出された机を、抱えて戻る" or "自分の席を探す")
		elseif s == "deru" then Hud.guide("ない席", "写真を持って、廊下へ出る")
		elseif s == "shitsu" then Hud.guide("長い廊下", "先にある、写真室へ入る")
		elseif s == "shashin" and not has("utsu") then Hud.guide("写っていない人", late > 90 and "後ろの列、左から三つ目" or late > 40 and "壁に落ちた影を、一つずつ見る" or "幕の前で、集合写真を見る")
		elseif s == "hoso" and not has("kane") then local n = get("Kane") or 0; Hud.guide("下校の鐘" .. (n > 0 and "　" .. n or ""), late > 100 and "土曜は四時間目まで。鐘を、四つ鳴らす" or "暦と時間割を見て、鐘を鳴らす")
		elseif s == "last" then Hud.guide("講堂", "舞台へ向かう")
		elseif s == "ie" then Hud.guide("帰り道", "家の戸を、叩く")
		elseif s == "hokora" then Hud.guide("帰り道", "声のする、祠へ")
		elseif s == "edo" then Hud.guide("霧の竹林", "倒れている人に、声をかける")
		else Hud.guide(nil) end
	end

	-------------------------------------------------- 空気：外は薄黄の霧。校舎の中は、灯りの下だけが明るい。江戸は、青い霧
	local out = Set.air[21]
	local MOOD = {
		out = { out[6], out[7], out[2], out[3], 0.52, Color3.new(1, 0.99, 0.95) },
		naka = { rgb(56, 52, 48), rgb(52, 52, 54), rgb(120, 116, 108), rgb(56, 52, 50), 0.16, Color3.new(1, 0.98, 0.93) },
		aka = { rgb(48, 36, 34), rgb(44, 38, 38), rgb(110, 84, 76), rgb(52, 34, 30), 0.14, Color3.new(1, 0.95, 0.91) },
		kodo = { rgb(46, 48, 52), rgb(48, 52, 58), rgb(108, 112, 116), rgb(48, 52, 58), 0.24, Color3.new(0.96, 0.98, 1) },
		edo = { Set.air[1][6], Set.air[1][7], Set.air[1][2], Set.air[1][3], 0.60, Color3.new(0.93, 0.98, 1) },
	} :: { [string]: any }
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local zone = ""
	local mood = table.clone(MOOD.naka)
	local function kuuki(y: number)
		local z = y > 124 and "edo" or y > 30 and "out" or y < -170 and "kodo" or y > -52 and y < -35 and "aka" or "naka"
		if z ~= zone then zone = z; mood = MOOD[z]; Lighting.Ambient, Lighting.OutdoorAmbient = mood[1], mood[2]; if air then air.Color, air.Decay = mood[3], mood[4] end end -- 部屋の間は、いつも暗転している
		Q.air, Q.tint = mood[5], mood[6]
	end
	local wind = Fx.sound("wind_low", nil, 0.04, 0.8, true)
	local pass, cry = 9, 14
	function Q.tick(r: BasePart, dt: number)
		local y, s = r.Position.Z / M, get("Step")
		kuuki(y)
		tsukue(r)
		taore(dt)
		kaasan(dt)
		Utsushi.step()
		wind.Volume = (zone == "out" or zone == "edo") and 0.12 or 0.03
		pass -= dt
		if pass <= 0 and not X.foe() and (s == "start" or s == "seki" or s == "deru") then -- 誰かが、気づかずに、横を通り過ぎる
			pass = 7 + math.random() * 7
			for i = 0, 5 do task.delay(i * 0.34, function() Fx.sound("step_wood", r.Position + Vector3.new((i - 2.5) * 5, 0, 5), 0.35 - math.abs(i - 2.5) * 0.06, 1.1) end) end
		end
		cry -= dt
		if cry <= 0 and (s == "hokora" or s == "edo") and not Hud.reading() then cry = 13 + math.random() * 8; Fx.wail(s == "hokora" and 0.32 or 0.2, s ~= "hokora") end
	end
	function Q.reset()
		st.saw, st.floor, st.muda, shown, put = false, false, 0, "", nil
		if lying then lying:destroy(); lying = nil end
		Utsushi.reset()
	end
	Props.lights()
	return Q
end
