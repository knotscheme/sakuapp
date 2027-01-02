--!strict
-- 八章「湯けむりの客」霧の湯治宿。湯気に倒れる灯・栓と曇る鏡・九つの独り言・二人の綴・名札の無い部屋・名を呼ぶ札と雷
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS, Lighting, UIS, Players = game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("UserInputService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Yu, Set = require(Shared.Config), require(Shared.Stage), require(Shared.Yu) :: any, require(Shared.Set) :: any
local Props, Fuda, Type = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Fuda")) :: any, require(script.Parent:WaitForChild("Type")) :: any
local M = C.M
local rgb = Color3.fromRGB
local FIRE, STEAM, BOLT = rgb(255, 176, 96), rgb(196, 202, 200), rgb(206, 226, 255)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now, Note = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now, X.Note
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.5, tint = Color3.new(0.95, 0.99, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end
	local function later(sec: number, s: string, go: () -> ()) task.delay(sec, function() if get("Step") == s and phase() == "path" then go() end end) end

	-------------------------------------------------- 湯気。dir へ流れる。近くにいる時だけ出す
	local yuge = {} :: { any }
	local function steam(x: number, y: number, z: number, size: Vector3, rate: number, puff: number, dir: Vector3, speed: number, sec: number, thin: number): any
		local o = Fx.spot(Props.at(x, y, z))
		o.CFrame = CFrame.lookAt(o.Position, o.Position + dir, math.abs(dir.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis)
		o.Size = size * M
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection, e.Enabled = SMOKE, rate, NumberRange.new(sec * 0.8, sec * 1.2), NumberRange.new(speed * 0.8 * M, speed * 1.2 * M), Enum.NormalId.Front, false
		e.Size, e.Transparency = NumberSequence.new(puff * 0.5 * M, puff * 1.5 * M), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, thin), NumberSequenceKeypoint.new(0.7, thin + (1 - thin) * 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.Rotation, e.RotSpeed, e.SpreadAngle = ColorSequence.new(STEAM), 0.8, NumberRange.new(0, 360), NumberRange.new(-14, 14), Vector2.new(9, 9)
		e.Parent = o
		local q = { o = o, e = e, x = x, y = y, on = true, rate = rate }
		table.insert(yuge, q)
		return q
	end
	local UP = Vector3.yAxis
	for i = -2, 2 do steam(i * 7, -198.6, -1.1, Vector3.new(6, 5, 0.1), 5, 2.6, UP, 0.7, 5, 0.72) end -- 沢
	for _, x in { -9, -3.5, 6, 11 } do steam(x, -178.9, 3.2, Vector3.new(3, 0.6, 0.1), 3, 2.2, UP, 0.8, 5, 0.75) end -- 階の間から
	steam(-1, -168.1, 0.9, Vector3.new(0.3, 0.3, 0.1), 5, 0.5, UP, 0.5, 2.6, 0.7) -- 鉄瓶
	steam(-0.55, -164.6, 0.45, Vector3.new(2.4, 0.4, 0.1), 5, 1.4, Vector3.new(0, 0, -1), 0.5, 4, 0.78) -- 暗い廊下から、這ってくる
	local bath = {} :: { any }
	for i = -1, 1 do table.insert(bath, steam(i * 3.3, -90.1, 0.5, Vector3.new(3.2, 4.6, 0.1), 3, 2.6, UP, 0.45, 6, 0.74)) end
	for i = -1, 1, 2 do steam(i * 4, 40 + i * 6, 0.2, Vector3.new(6, 14, 0.1), 5, 2.4, UP, 0.35, 6, 0.80) end -- 奥座敷の湯
	for i, x in { -4.6, 0, 4.6 } do steam(x, -70.8, 0.1, Vector3.new(3, 2, 0.1), 1.6, 1.2, UP, 0.2, 5, 0.86) end

	do -- 飴の壺の、硝子の胴（飴と蓋は、舞台の部品）
		local o = Fx.spot(Props.at(6.63, -68.42, 1.862)) :: any
		o.Shape, o.Material, o.Color, o.Transparency, o.Reflectance = Enum.PartType.Cylinder, Enum.Material.Glass, rgb(206, 224, 216), 0.70, 0.06
		o.Size = Vector3.new(0.226, 0.19, 0.19) * M
		o.CFrame = CFrame.new(Props.at(6.63, -68.42, 1.862)) * CFrame.Angles(0, 0, math.rad(90))
	end
	-------------------------------------------------- 水。舞台の板は隠し、画面が張る
	local function grab(n: string): { any }
		local l = {}
		for _, k in Stage.data.set[n] or {} do for _, o in X.map:GetChildren() do if o.Name == k and o:IsA("BasePart") then table.insert(l, o) end end end
		return l
	end
	for _, n in { "Sawa8", "Yu8", "YuOku8" } do for _, o in grab(n) do o.Transparency = 1 end end
	local function mizu(x: number, y: number, z: number, w: number, d: number, color: Color3, clear: number): any
		local o = Props.water(CFrame.new(Props.at(x, y, z)), Vector3.new(w, 0.03, d) * M) :: any
		o.Color, o.Transparency, o.Reflectance = color, clear, 0.10
		return o
	end
	mizu(0, -198.6, -1.25, 92, 9.2, rgb(40, 52, 54), 0.18)
	local yu = mizu(0, -90.1, 0.24, 10.5, 5.3, rgb(98, 128, 104), 0.22)
	local DEEP = rgb(22, 32, 36)
	local umi = mizu(0, 46, 0.14, 23, 42, DEEP, 0.16)
	local level = 0.24

	-------------------------------------------------- 同じ廊下：四つ角の灯。湯気が、正しい方から流れて来て、火を反対へ倒す
	local tx, ty = pt.tsuji[1], pt.tsuji[2]
	local hi = {} :: { any }
	for i = 0, 3 do
		local o = Fx.spot(Props.at(tx, ty, 0.3)) :: any
		o.Shape, o.Material, o.Color, o.Transparency, o.Size = Enum.PartType.Ball, Enum.Material.Neon, FIRE:Lerp(rgb(255, 236, 190), 1 - i / 3), 0.04 + i * 0.12, Vector3.one * (0.105 - i * 0.022) * M
		hi[i + 1] = o
	end
	local kaze: { [string]: any } = {}
	for _, w in Yu.WAYS do
		local e = Yu.exits[w]
		local to = Vector3.new(e[1], 0, -e[2]).Unit -- 出口から、辻へ向く（世界の x は左右が逆）
		kaze[w] = steam(tx + e[1] * 0.86, ty + e[2] * 0.86, 0.35, Vector3.new(2.6, 0.5, 0.1), 13, 1.3, to, 1.9, 5.2, 0.62)
		kaze[w].way = w
	end
	local lx, ly = 0, 0
	local function akari(dt: number)
		local wx, wy = Yu.lean(get("Way") == "" and "F" or get("Way") or "F")
		local k = math.min(1, dt * 2.5)
		lx += (wx - lx) * k; ly += (wy - ly) * k
		local t = os.clock()
		for i, o in hi do
			local u = (i - 1) / 3
			local bend = u ^ 1.5 * (0.24 + 0.03 * math.noise(t * 5, i))
			local n = Vector3.new(math.noise(t * 6, i, 1), 0, math.noise(t * 6, i, 2)) * 0.03 * u * M
			o.Position = Props.at(tx + lx * bend, ty + ly * bend, 0.31 + u * 0.17) + n
		end
		for w, q in kaze do q.on = get("Step") == "rouka" and get("Way") == w end
	end

	-------------------------------------------------- 大浴場：栓を回すと湯が満ち、鏡が曇る。曇りの中に、指でなぞった字が浮く
	local valve = {} :: { any }
	for i, n in { "Sen8A", "Sen8B" } do
		local y = -101.6 + (i - 1) * 3.9
		local fall = Fx.spot(Props.at(6.56, y, 0.68)) :: any
		fall.Shape, fall.Size, fall.CFrame, fall.Color, fall.Material = Enum.PartType.Cylinder, Vector3.new(0.54, 0.11, 0.11) * M, CFrame.new(Props.at(6.56, y, 0.68)) * CFrame.Angles(0, 0, math.rad(90)), rgb(186, 206, 196), Enum.Material.Glass
		local snd = Fx.sound("water", fall, 0, 1.3, true)
		local parts = {}
		for _, o in grab(n) do table.insert(parts, { o, o.CFrame }) end
		valve[i] = { fall = fall, snd = snd, parts = parts, turn = 0, open = 0, steam = steam(6.4, y, 0.5, Vector3.new(0.8, 0.8, 0.1), 7, 1.6, UP, 0.5, 4.5, 0.7) }
	end
	local glass = grab("Kagami8")
	for _, o in glass do for _, a in o:GetChildren() do if a:IsA("SurfaceAppearance") then a:Destroy() end end; o.Material, o.Color, o.Reflectance = Enum.Material.Glass, rgb(58, 66, 66), 0.22 end
	local names = {} :: { any }
	for i, s in { "松", "竹", "梅" } do
		local p = Props.at(-7.24, -104.8 + (i - 1) * 2.7, 1.9)
		local o = Fx.spot(p) :: any
		o.Size, o.CFrame = Vector3.new(1.2, 1.6, 0.02) * M, CFrame.lookAt(p, p - Vector3.xAxis)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.Brightness, g.Parent = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(300, 400), 1, 1, o
		names[i] = Type.new(g, { ruby = false, size = 190, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = rgb(38, 46, 46), alpha = 0, z = 2 })
		names[i]:set(s); names[i]:show(0)
	end
	local fog, seen = 0, -1
	do -- 腰掛けの上の、割れた手鏡
		local o = Fx.spot(Props.at(-6.0, -102.8, 0.33)) :: any
		o.Shape, o.Material, o.Color, o.Reflectance, o.Transparency, o.Size = Enum.PartType.Cylinder, Enum.Material.Metal, rgb(120, 104, 70), 0.2, 0, Vector3.new(0.02, 0.22, 0.22) * M
		o.CFrame = CFrame.new(o.Position) * CFrame.Angles(0, 0.4, math.rad(90))
		Props.glint(-5.8, -102.8, 0.7)
	end
	local function ofuro(dt: number)
		local n = get("Sen") or ""
		local done = table.find({ "tanuki", "kyaku", "futari", "kagami", "you", "name", "last", "boss", "purge" }, get("Step")) ~= nil
		for i, v in valve do
			local on = done or string.find(n, tostring(i), 1, true) ~= nil
			v.open += math.clamp((on and 1 or 0) - v.open, -dt, dt / 1.6)
			for _, q in v.parts do q[1].CFrame = q[2] * CFrame.Angles(-v.open * math.pi * 1.5, 0, 0) end
			v.fall.Transparency = 1 - 0.55 * v.open
			v.snd.Volume = 0.35 * v.open
			v.steam.on = v.open > 0.5
		end
		local k = done and 2 or #n
		level += math.clamp(0.24 + 0.11 * k - level, -dt * 0.05, dt * 0.05)
		yu.CFrame = CFrame.new(Props.at(0, -90.1, level + math.sin(os.clock() * 0.8) * 0.004))
		for _, q in bath do q.rate = 2.4 + 3 * k end
		fog += math.clamp(((get("Kumori") == true or done) and 1 or 0.12 * k) - fog, -dt, dt / 3.5)
		if math.abs(fog - seen) > 0.01 then
			seen = fog
			for _, o in glass do o.Color, o.Reflectance = rgb(58, 66, 66):Lerp(rgb(176, 186, 182), fog), 0.22 * (1 - fog) end
			for _, t in names do t:show(math.clamp((fog - 0.6) / 0.4, 0, 1) * 0.9) end
		end
	end

	-------------------------------------------------- 人。模型があれば、立たせる
	local folk: { [string]: any } = {}
	local function stand(key: string, model: string, x: number, y: number, z: number, clip: string?)
		if folk[key] or not X.models:FindFirstChild(model) then return end
		local p = X.Puppet.new(model)
		p:play(clip or "idle")
		folk[key] = { p = p, at = Props.at(x, y, z), yaw = 0, turn = true } -- 0 は、来る人の方（手前）を向く
	end
	local function leave(key: string) local q = folk[key]; if q then q.p:destroy(); folk[key] = nil end end
	local function gather(dt: number, r: BasePart)
		local s = get("Step")
		if s == "start" or s == "choba" or s == "rouka" then stand("okami", "okami", pt.okami[1] + 0.35, pt.okami[2], 0) else leave("okami") end
		if s == "futari" then stand("nise1", "tsuzuri", -2.2, -34.6, 0); stand("nise2", "tsuzuri", 2.2, -34.6, 0) else leave("nise1"); leave("nise2") end
		if s == "kagami" then leave(get("Nise") == 1 and "nise1" or "nise2") end
		if s == "you" or s == "name" then 
			stand("you", "yoko", pt.you[1], pt.you[2] + 0.9, 0, "uzuku")
			local q = folk.you
			if q and not q.bare then -- 横を向いて、膝を抱えている。刀は、まだ持っていない
				q.bare, q.turn, q.yaw = true, false, -1.2
				for _, o in q.p.model:GetDescendants() do if o:IsA("BasePart") and (string.find(o.Name, "^M_Weapon") or string.find(o.Name, "^M_Saya")) then o.Transparency = 1 end end
				if s == "name" and not Hud.talking() then st.kao = true end
			end
			if q and st.kao and not q.turn then q.turn = true; q.p:play("idle", { fade = 0.9 }) end -- 顔を上げて、立ち、こちらを向く
		else leave("you"); st.kao = nil end
		for k, q in folk do
			local v = (r.Position - q.at) * Vector3.new(1, 0, 1)
			if q.turn and v.Magnitude > 0.5 and v.Magnitude < 9 * M then q.yaw += math.clamp((math.atan2(-v.X, -v.Z) - q.yaw + math.pi) % (2 * math.pi) - math.pi, -dt * 1.6, dt * 1.6) end
			q.p:update(dt, CFrame.new(q.at) * CFrame.Angles(0, q.yaw, 0))
		end
	end

	-------------------------------------------------- 調べる物
	add("女将に声をかける", "話す", { 2.7, -175.2 }, function()
		Hud.say({ "@okami1", "連れなど、いない。", "@okami2", "@okami3" }); look("okami")
	end, step("choba"))
	add("宿帳を読む", "読む", { 2.7, -173.9 }, function()
		if not has("okami") then Hud.say({ "先に、女将へ、ひと声かけよう。" }) return end
		Hud.letter("yadocho"); look("yado")
	end, step("choba"))
	for i, k in { "oke1", "oke2" } do add("湯桶を割る", "割る", pt[k], function() Fx.sound("crack", Props.at(pt[k][1], pt[k][2], 0.3), 0.8, 1.1); look("oke") end, function() return get("Step") == "rouka" and (get("Wave") or 0) ~= 0 end) end
	add("割れた手鏡を見る", "見る", { -5.6, -102.9 }, function()
		Hud.say({ "錆びた、手鏡だ。何も、映らない。", "……息がかかった所だけ、誰かの指の跡が、浮いて、消えた。" }); look("tekagami")
	end, step("yudono"))
	for i = 1, 2 do
		add(i == 1 and "手前の栓を開ける" or "奥の栓を開ける", "回す", pt["sen" .. i], function() look("sen" .. i) end, function() return get("Step") == "yudono" and string.find(get("Sen") or "", tostring(i), 1, true) == nil end)
	end
	add("大きな鏡を見る", "見る", { -6.4, -101.8 }, function()
		if get("Kumori") == true then look("kagami") return end
		Hud.say(has("tekagami") and { "磨かれた鏡に、灯りだけが映っている。", "曇れば、跡が出るのかもしれない。" } or { "磨かれた鏡に、灯りだけが映っている。……私は、映っていない。" })
	end, step("yudono"))
	local ROOM = step("kyaku")
	add("櫛と、鋏を見る", "見る", { -3.4, -69.4 }, function() st.saw = (st.saw or "") .. "1"; Hud.say({ "松の間。黄楊の櫛と、裁ち鋏。", "鋏の刃は、合わせが、逆だ。……右の手では、切れない。" }) end, ROOM)
	add("大工道具と、守りを見る", "見る", { 1.2, -69.4 }, function() st.saw = (st.saw or "") .. "2"; Hud.say({ "竹の間。よく使い込んだ、鉋と、鑿。", "机に、木の守り。裏に「水除け」。……泳げない者が、持つ物だ。" }) end, ROOM)
	add("小さな下駄を見る", "見る", { 5.6, -70.6 }, function() st.saw = (st.saw or "") .. "3"; Hud.say({ "梅の間。手のひらに載るほどの、小さな下駄。" }) end, ROOM)
	add("棚の壺を見る", "見る", { 6.5, -68.5 }, function() st.saw = (st.saw or "") .. "3"; Hud.say({ "棚の上に、飴の壺。子どもには、届かない高さだ。" }) end, ROOM)
	add("九つの独り言を、聞き分ける", "聞く", pt.fuda, function() Fuda.open() end, function() return get("Step") == "kyaku" and (get("Wave") or 0) == 0 end)
	Fuda.send = function(s: string) look("wake:" .. s) end
	-- 二人の綴：三つの問い。知りすぎている方が、偽物
	local function talk(i: number)
		local side = i == 1 and "左の綴" or "右の綴"
		local list = {}
		for k, q in Yu.twin do table.insert(list, { q.q, function() if Hud.speak then Hud.speak(get("Nise") == i and q.vf or q.vr) end; Hud.say({ side .. "「" .. (get("Nise") == i and q.fake or q.real) .. "」" }) end }) end
		table.insert(list, { "おまえが、偽物だ", function() if get("Step") == "futari" then look("nise" .. i) end end })
		Hud.menu(side, "二人とも、同じ顔で、こちらを見ている", list)
	end
	add("左の綴に聞く", "話す", { -2.2, -35.9 }, function() talk(1) end, step("futari"))
	add("右の綴に聞く", "話す", { 2.2, -35.9 }, function() talk(2) end, step("futari"))
	add("娘に、声をかける", "話す", pt.you, function() look("you") end, function() return get("Step") == "you" and not has("you") end)
	flag("okami", { 3.4, -174.9 }, 1.9); flag("yado", { 3.3, -173.9 }, 1.5); flag("guchi", { pt.guchi[1], -164.6 }, 1.6); flag("te", { -5.8, -102.9 }, 0.9); flag("sen1", { 6.6, -101.6 }, 2.7); flag("sen2", { 6.6, -97.7 }, 2.7)
	flag("kagami", { -7.0, -101.8 }, 2.4); flag("fuda", pt.fuda, 1.3); flag("matsu", { -3.4, -69.5 }, 1.0); flag("take", { 1.2, -69.5 }, 1.0); flag("ume", { 5.9, -69.4 }, 1.2)
	flag("nise1", { -2.2, -34.6 }, 1.9); flag("nise2", { 2.2, -34.6 }, 1.9); flag("you", { pt.you[1], pt.you[2] + 0.9 }, 1.9); flag("door", { 0, -178.2 }, 2.2)
	Props.sheet(pt.fuda[1], pt.fuda[2], 0.03)

	-------------------------------------------------- 名を呼ぶ札：鵺と戦う間だけ、画面の下に並ぶ
	local tags = Hud.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -Hud.px(74)), Size = UDim2.fromOffset(Hud.px(320), Hud.px(56)), BackgroundTransparency = 1, Visible = false }, Hud.gui)
	local ask = Type.new(tags, { ruby = false, size = Hud.px(15), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 0, -Hud.px(5)), color = rgb(236, 226, 204), z = 5 })
	local tag: { [string]: any } = {}
	local called = 0
	local function call(id: string)
		if get("Step") ~= "boss" or (tag[id] and tag[id].gone) or Hud.choosing() or os.clock() - called < 0.6 then return end
		called = os.clock()
		Fx.sound("rustle", nil, 0.5, 1.3)
		look("na:" .. id)
	end
	for i, id in Yu.order do
		local b = Hud.make("TextButton", { Position = UDim2.fromOffset(Hud.px((i - 1) * 108), 0), Size = UDim2.fromOffset(Hud.px(104), Hud.px(56)), BackgroundColor3 = rgb(62, 46, 32), BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 3 }, tags)
		local edge = Hud.make("Frame", { Position = UDim2.new(0, 0, 1, -Hud.px(3)), Size = UDim2.new(1, 0, 0, Hud.px(3)), BackgroundColor3 = rgb(150, 118, 70), BorderSizePixel = 0, ZIndex = 4 }, b)
		local t = Type.new(b, { ruby = false, size = Hud.px(19), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.34), color = rgb(236, 226, 204), z = 5 })
		Type.new(b, { ruby = false, size = Hud.px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.74), color = rgb(222, 190, 128), z = 5 }):set(Yu.souls[id].kuse) -- その人の癖。鵺の動きと見比べる
		t:set((Hud.touch and "" or i .. "　") .. Yu.souls[id].name)
		tag[id] = { b = b, t = t, edge = edge, gone = false }
		b.Activated:Connect(function() call(id) end)
	end
	UIS.InputBegan:Connect(function(i: InputObject, used: boolean)
		if used or not tags.Visible or Hud.choosing() then return end
		local k = i.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if k >= 1 and k <= 3 then call(Yu.order[k]) end
	end)
	local function clear() for _, q in tag do q.gone = false; q.b.Visible = true end end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		choba = { "土間に、草履が、きちんと並んでいる。……客の声は、しない。" },
		rouka = { "三つの間の、名の所だけが、白い。", "その下に、一字。「陽」。……「昭和」。知らない、年号だ。", "奥の廊下から、湯の匂いがする。" },
		yudono = { "廊下が、ようやく、終わった。", "大きな浴場だ。湯は、半分しか、入っていない。" },
		tanuki = { "曇った鏡に、三つの字が浮いた。「松・竹・梅」。", "……背中で、大きな息が、聞こえた。" },
		kyaku = { "三つの客間が、並んでいる。誰も、いない。", "それでも、声だけが、混ざって、聞こえてくる。" },
		futari = { "声が、三人に、分かれた。", "襖の先に、綴が、立っている。……二人。", "「「あちらが、偽物です。」」" },
		you = { "鏡が割れて、綴は、一人になった。", "奥の部屋から、あの声が聞こえる。……はじめの晩から、ずっと、聞こえていた声だ。" },
		name = { "三人の名を、寄せる時だ。", "綴の帳面が、三枚、開いている。" },
		last = { "湯の沈んだ、奥の座敷だ。", "空が、割れている。" },
	}
	function Q.step(s: string)
		if STEP[s] and s ~= "name" then Hud.say(STEP[s]) end
		if s ~= "kyaku" then Fuda.close() end
		if s == "name" then
			task.spawn(function() -- 話し終えてから、帳面を開く（娘が顔を上げる所を、隠さない）
				while Hud.talking() do task.wait(0.1) end
				if get("Step") == "name" then Hud.say(STEP.name); Note.turn(get("Na") or 1) end
			end)
		elseif s == "boss" then
			clear()
			Fx.wail(0.6, true)
			later(4.6, "boss", function() Hud.title("鵺", "", 2.4) end)
			later(8, "boss", function() Hud.tip("鵺は、三人が混ざった姿。動きを見て、合う名の札を押す") end)
			later(15, "boss", function() Hud.tip("湯が光ったら、畳の上へ") end)
			later(20, "boss", function() Hud.tip("") end)
		elseif s == "purge" then
			Hud.tip("膝をついた鵺に近づき、最後の一太刀で祓う（斬る）")
			later(0.9, "purge", function()
				if (get("Kotoba") or 0) ~= 0 then return end
				Hud.menu("煙の中で、澪が、こちらを見ている", "櫛を、左の手で、握っている", {
					{ "待っている人が、いる", function() look("koto1") end },
					{ "もう、待たなくていい", function() look("koto2") end },
				})
			end)
		end
	end
	function Q.warp(c: any)
		if c == "rouka" then Fx.sound("step_wood", nil, 0.4, 0.8)
		elseif c == "modoru" then Hud.say((st.lost or 0) >= 2 and { "また、帳場だ。", "湯気は、湯のある方から来る。……灯が倒れているのは、その反対だ。" } or { "……帳場に、戻っている。", "四つ角の灯が、倒れていた。風は、無いのに。" })
		elseif c == "yudono" then Fx.sound("water", nil, 0.4, 0.7)
		elseif c == "oku0" then Fx.sound("wind_low", nil, 0.5, 0.6); Fx.wail(0.4, true) end
	end
	local function strike(p: Vector3) -- 空から、折れ曲がって落ちる
		local a = p + Vector3.new(math.random(-9, 9), 22 * M / 3.2, math.random(-6, 10))
		for i = 1, 5 do
			local b = i == 5 and p or a:Lerp(p, 1 / (6 - i)) + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
			Fx.streak(a, b, 0.9 - i * 0.08, BOLT, 0.32)
			a = b
		end
		Fx.splash(p, 1.1)
	end
	local glow, bolt = 0, false
	function Q.event(k: string, a: any, b: any, c: any)
		if k == "k8_michi" then
			if a then
				st.lost = 0
				Fx.sound("bell", nil, 0.25, 0.9 + b * 0.1)
				if b == 1 then Hud.say({ "同じ四つ角だ。……だが、湯の匂いが、濃くなった。" }) end
			else st.lost = (st.lost or 0) + 1 end
		elseif k == "k8_oke" then Fx.sound("splash", nil, 0.6, 1); Hud.tip("湯が流れて、床が乾いた。垢嘗めは、しばらく滑れない"); task.delay(4, function() Hud.tip("") end)
		elseif k == "k8_sen" then
			Fx.sound("creak", Props.at(6.9, -101.6 + (a - 1) * 3.9, 2), 0.8, 0.8); Fx.sound("splash", nil, 0.4, 0.7)
			if #(get("Sen") or "") < 2 then Hud.say({ "栓が、重く回った。湯が、流れ込む。", "……まだ、足りない。" }) else Hud.say({ "湯気が、浴場いっぱいに、満ちていく。" }) end
		elseif k == "k8_kama" then Hud.tip("煙が晴れると、茶釜が三つ。……湯気の出ていない物が、一つ"); task.delay(6, function() Hud.tip("") end)
		elseif k == "real" then
			Fx.hit(1.2); Hud.flash(rgb(236, 236, 230), 0.45); Fx.sound("break", nil, 0.7, 0.8)
			Hud.tip("本物だ。いまだ、斬り込め"); task.delay(4, function() Hud.tip("") end)
		elseif k == "k8_zeni" then Hud.say({ "@zeni1", "化け狸が、目を丸くして、尻もちをついた。" })
		elseif k == "k8_gomen" then Hud.say({ "化け狸は、蓋を脱いで、頭を下げた。", "@tanuki1", "襖が、一枚、開いた。" })
		elseif k == "k8_wake" then Fuda.count(a); if a >= #Yu.words then task.delay(1.4, function() Fuda.close(); Hud.letter("tefuda") end); Fx.sound("bell", nil, 0.5, 1.1) end
		elseif k == "k8_nise" then
			Fx.sound("break", nil, 0.9, 1.2); Hud.flash(rgb(230, 238, 240), 0.4)
			Hud.say(a and { "話していない事を、知っていた。", "偽物の顔に、ひびが、走った。" } or { "@tsuzuri4", "後ろの綴が、音もなく、笑った。" })
			later(3.6, "kagami", function() Hud.tip("鏡は、直前に見せた技を返す。弱い技を見せて、溜め斬りで割る") end)
			later(10, "kagami", function() Hud.tip("") end)
		elseif k == "k8_hibi" then Fx.sound("break", nil, 0.9, 1.4); Hud.tip("鏡に、ひびが入った。いまだ、斬り込め"); task.delay(3, function() Hud.tip("") end)
		elseif k == "k8_you" then
			Hud.say({ "見たことのない、灰色の着物の娘が、うずくまっている。", "ずっと聞こえていた声は、言葉だった。……誰にも、届いていなかっただけだ。", "胸の名札は、墨に濡れて、「陽」の一字しか、読めない。", "@nanashi27", "娘が、顔を上げた。", "@yoko1" }, function() st.kao = true end, function(i) if i >= 5 then st.kao = true end end)
			Fx.sound("suzu", nil, 0.5, 1)
		elseif k == "k8_na" then
			local q = Yu.souls[Yu.order[a] or ""]
			if a >= #Yu.order then Note.close() else Note.turn(a + 1) end
			Fx.sound("bell", nil, 0.9, 0.8 + a * 0.08); Hud.flash(rgb(240, 238, 228), 0.3)
			if q then task.delay(0.4, function() Hud.title(q.name, "忘れられていた名を、取り戻した", 3.4) end) end
		elseif k == "k8_hikari" then Fx.sound("ji_naru", nil, 0.7, 1.4); Hud.tip("湯が、光っている。畳の上へ"); task.delay(2.2, function() Hud.tip("") end)
		elseif k == "k8_yobu" then
			local q = Yu.souls[a]
			if b and q then
				if tag[a] then tag[a].gone = true; tag[a].b.Visible = false end
				Hud.flash(rgb(240, 238, 228), 0.35); Fx.sound("bell", nil, 0.9, 1.1); Fx.wail(0.5)
				if Hud.speak then Hud.speak(({ mio = "nanashi30", genji = "nanashi31", otama = "nanashi32" })[a]) end -- 名を呼ぶ
				Hud.title(q.name, "鵺の影から、離れた", 2.2)
				Hud.tip("ひざをついた。いまだ、斬り込め"); task.delay(3.4, function() Hud.tip("") end)
				local m; for _, e in X.Mobs.list do if e.kind == "nue" then m = e end end
				if m then for i = 0, 3 do Fx.motes("ash", m.cf.Position + Vector3.new(0, 2 + i * 1.6, 0), UP, 2) end end
			elseif tag[a] then
				tag[a].edge.BackgroundColor3 = rgb(170, 40, 28)
				task.delay(0.8, function() st.can = nil end)
			end
		end
	end
	function Q.named() Fx.wail(0.5) end
	function Q.open()
		clear()
		later(4.5, "start", function() Hud.say({ "切り取られた紙の裏に、湯治宿の判があった。", "橋の先に、灯りが見える。……誰か、泊まっている。" }) end)
	end
	-- 送り：三人が、元の姿で立つ。澪には、選んだ言葉が届く。面の剣士は、章の終わりの場面で（After）
	local okuri = {} :: { any }
	local function rise(model: string, p: Vector3, face: Vector3)
		if not X.models:FindFirstChild(model) then return end
		local f = X.Puppet.new(model)
		local skin = {}
		for _, o in f.model:GetDescendants() do if o:IsA("MeshPart") then table.insert(skin, o); o.Transparency = 1 end end
		f:play("idle")
		local v = (face - p) * Vector3.new(1, 0, 1)
		table.insert(okuri, { p = f, cf = v.Magnitude > 0.1 and CFrame.lookAt(p, p + v) or CFrame.new(p), skin = skin, v = 1, to = 0, name = model })
	end
	local function send_(name: string) for _, q in okuri do if q.name == name and q.to == 0 then q.to = 1; for i = 0, 5 do Fx.motes("ash", q.cf.Position + Vector3.new(0, (0.3 + i * 0.26) * M, 0), UP, 1) end end end end
	local function hush(most: number) local t = 0; task.wait(0.2); while t < most and Hud.talking() do t += task.wait(0.1) end; task.wait(0.4) end -- 台詞が終わるまで待つ
	function Q.win()
		Hud.menu(nil)
		local r = X.root()
		local at = r and r.Position or Props.at(0, 40, 1)
		local f = Props.at(math.clamp(-at.X / M, -4, 4), math.clamp(at.Z / M + 3, 30, 54), 0.22)
		for i, n in { "genji", "mio", "otama" } do rise(n, f + Vector3.new((i - 2) * 1.3 * M, 0, 0), at) end
		Hud.say({ "@genji1", "渡ってきた、と答えると、大工は、照れたように、頭をかいた。" })
		hush(12)
		send_("genji")
		Hud.say({ "@otama1", "見つけた、と言うと、小さな下駄の音が、駆けていった。" })
		hush(12)
		send_("otama")
		local w = get("Kotoba") or 0
		Hud.say(w == 2 and { "@nanashi28", "@mio1", "澪は、櫛を、左の手に、持ち直した。" } or { "@nanashi29", "@mio2", "澪は、櫛を、胸に、しまった。" })
		hush(19)
		send_("mio")
		task.wait(1.6)
	end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		local s = get("Step")
		if phase() == "path" and not X.foe() then
			if s == "start" then on.door = "湯治宿"
			elseif s == "choba" then if has("okami") then on.yado = "宿帳" else on.okami = "女将" end
			elseif s == "rouka" then local r = X.root(); if r and r.Position.Z < -160 * M then on.guchi = "奥の廊下" end
			elseif s == "yudono" then
				if get("Kumori") == true then on.kagami = "曇った鏡"
				else
					if not has("tekagami") then on.te = "手鏡" end
					for i = 1, 2 do if not string.find(get("Sen") or "", tostring(i), 1, true) then on["sen" .. i] = "栓" end end
				end
			elseif s == "kyaku" and (get("Wave") or 0) == 0 then
				on.fuda = "独り言"
				local w = st.saw or ""
				if not string.find(w, "1") then on.matsu = "松の間" end; if not string.find(w, "2") then on.take = "竹の間" end; if not string.find(w, "3") then on.ume = "梅の間" end
			elseif s == "futari" then on.nise1, on.nise2 = "左の綴", "右の綴"
			elseif s == "you" and not has("you") then on.you = "声のする方" end
		end
		for k, f in flags do f.set(on[k]) end
		tags.Visible = phase() == "path" and s == "boss" and not Hud.choosing()
		if tags.Visible then -- 呼べる間だけ、札が明るくなる。誰かは、動きを見て選ぶ
			local m, left = nil, false
			for _, e in X.Mobs.list do if e.kind == "nue" then m = e end end
			for _, q in tag do if not q.gone then left = true end end
			local to = m and m.alive and m.o:GetAttribute("Sign") or 0
			local can = left and workspace:GetServerTimeNow() < to
			if can ~= st.can or left ~= st.left then
				st.can, st.left = can, left
				ask:set(not left and "" or can and "いまの動きは、だれ？　名を呼ぶ" or "動きを見て、合う名を呼ぶ")
				ask:color(can and rgb(255, 214, 128) or rgb(200, 192, 174))
				for _, q in tag do q.b.BackgroundTransparency = can and 0 or 0.45; q.b.BackgroundColor3 = can and rgb(104, 62, 26) or rgb(62, 46, 32); q.edge.BackgroundColor3 = can and rgb(255, 206, 110) or rgb(150, 118, 70) end
			end
		end
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("霧の湯治宿", "橋を渡り、宿へ入る")
		elseif s == "choba" then Hud.guide("帳場", has("okami") and "宿帳を読む" or "女将に、声をかける")
		elseif s == "rouka" then Hud.guide("同じ廊下　" .. (get("Fork") or 0) .. " / " .. Yu.TURNS, late > 80 and "灯の火が倒れている方の、反対へ曲がる" or late > 30 and "湯気は、湯のある方から流れてくる" or "四つ角の灯を見て、曲がる")
		elseif s == "yudono" then Hud.guide("湯気の宿帳", get("Kumori") == true and "曇った鏡を見る" or (has("tekagami") or late > 50) and "栓を二つ開けて、湯を満たす" or "浴場を調べる")
		elseif s == "kyaku" and (get("Wave") or 0) == 0 then Hud.guide("混ざった三人", late > 120 and "左の手の人。水の怖い人。背の低い子" or #(st.saw or "") >= 3 and "廊下の紙で、九つの独り言を分ける" or "三つの間の、忘れ物を見る")
		elseif s == "futari" then Hud.guide("二人の綴", late > 60 and "まだ話していない事を、知っている方が、偽物" or "二人に、同じ事を聞く")
		elseif s == "you" then Hud.guide("名札の無い部屋", "声の主に、声をかける")
		elseif s == "name" then Hud.guide("名寄せ　" .. (get("Na") or 1) .. " / 3", late > 180 and "差し出した者：澪は連れ合い、源次は大工の仲間、おたまは村の大人" or "帳面を開き、三人の名を、一人ずつ寄せる")
		elseif s == "last" then Hud.guide("奥座敷", "奥へ進む")
		else Hud.guide(nil) end
	end

	-------------------------------------------------- 空気：外は霧の夜。中は、湯気に灯りのにじむ暗がり。奥座敷は、嵐の青
	local out = Set.air[8]
	local IN = { rgb(50, 46, 42), rgb(40, 38, 36), rgb(120, 110, 98), rgb(56, 48, 42) }
	local OKU = { rgb(40, 48, 58), rgb(56, 68, 86), rgb(92, 106, 122), rgb(36, 44, 56) }
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local mood = { out[6], out[7], out[2], out[3] }
	local zone, sky = "", 0
	local function kuuki(dt: number, y: number)
		local z = y < -178 and "out" or y > 20 and "oku" or "in"
		local want = z == "out" and { out[6], out[7], out[2], out[3] } or z == "oku" and OKU or IN
		if z ~= zone then zone = z; if z ~= "out" and mood[1] ~= want[1] and y > -160 then mood = table.clone(want) end end -- 暗転の間に移る所は、すぐ替える
		sky = math.max(0, sky - dt * 3.2)
		for i = 1, 4 do mood[i] = mood[i]:Lerp(want[i], math.min(1, dt * 1.6)) end
		Lighting.Ambient, Lighting.OutdoorAmbient = mood[1]:Lerp(rgb(150, 164, 190), sky * 0.6), mood[2]:Lerp(rgb(170, 186, 214), sky * 0.6)
		if air then air.Color, air.Decay = mood[3], mood[4] end
		Q.air = z == "out" and 0.52 or z == "oku" and 0.26 or y > -112 and y < -84 and 0.30 or 0.18
		Q.tint = z == "oku" and Color3.new(0.92, 0.97, 1) or z == "in" and Color3.new(1, 0.98, 0.93) or Color3.new(0.95, 0.99, 1)
	end
	local wind = Fx.sound("wind_low", nil, 0.05, 0.8, true)
	local drip = Fx.sound("water", nil, 0.04, 0.6, true)
	local thunder, cry, scan = 6, 12, 0
	local steamOn: { [any]: any } = {}
	function Q.tick(r: BasePart, dt: number)
		local y, s = r.Position.Z / M, get("Step")
		kuuki(dt, y)
		akari(dt)
		ofuro(dt)
		gather(dt, r)
		Fuda.step()
		scan -= dt
		if scan <= 0 then
			scan = 0.3
			for _, q in yuge do
				local v = q.on and math.abs(q.y - y) < 26
				if q.e.Enabled ~= v then q.e.Enabled = v end
				if math.abs(q.e.Rate - q.rate) > 0.4 then q.e.Rate = q.rate end
			end
			-- 茶釜：湯気の出る物が、偽物
			for _, m in X.Mobs.list do
				if m.o:GetAttribute("Yuge") and not steamOn[m] then
					local e = Instance.new("ParticleEmitter")
					e.Texture, e.Rate, e.Lifetime, e.Speed, e.Color, e.LightInfluence = SMOKE, 14, NumberRange.new(1, 1.8), NumberRange.new(3, 5), ColorSequence.new(STEAM), 0.7
					e.Size, e.Transparency, e.Rotation = NumberSequence.new(0.8, 3.4), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }), NumberRange.new(0, 360)
					local o = Fx.spot(m.cf.Position + Vector3.new(0, 1.9 * M, 0))
					e.Parent = o
					steamOn[m] = { o, m.o }
				end
			end
			for m, q in steamOn do if not q[2].Parent or not m.alive then q[1]:Destroy(); steamOn[m] = nil end end
		end
		wind.Volume = zone == "oku" and 0.16 or zone == "out" and 0.10 or 0.03
		drip.Volume = y > -112 and y < -84 and 0.10 or zone == "oku" and 0.08 or zone == "out" and y > -206 and y < -190 and 0.12 or 0.02
		-- 奥座敷：遠くの稲妻。音は、遅れて届く
		thunder -= dt
		if thunder <= 0 then
			thunder = 7 + math.random() * 9
			if zone == "oku" and not Hud.reading() then
				sky = 1
				local x = math.random(-10, 10)
				local a = Props.at(x, 92, 26)
				for i = 1, 5 do local b = a + Vector3.new(math.random(-8, 8), -13, math.random(-3, 3)); Fx.streak(a, b, 1.6 - i * 0.2, BOLT, 0.4); a = b end
				task.delay(0.9 + math.random(), function() Fx.sound("ji_naru", nil, 0.35, 0.8) end)
			end
		end
		-- 湯が光って、少し後に落ちる
		local h = get("Hikari") or 0
		if h > 0 then bolt = true; glow = math.min(1, glow + dt * 2.6)
		else
			if bolt then
				bolt = false; sky = 1
				Hud.flash(BOLT, 0.35); Fx.sound("break", nil, 0.8, 0.6); Fx.sound("ji_wareru", nil, 0.9, 1.2); Fx.hit(1)
				for i = -1, 1 do
					for _ = 1, 8 do -- 畳でない所を選んで落とす
						local x, z = i * 4 + math.random() * 5 - 2.5, 34 + math.random() * 22
						if Stage.lift(x, z) == 0 then strike(Props.at(x, z, 0.15)) break end
					end
				end
			end
			glow = math.max(0, glow - dt * 4)
		end
		if zone == "oku" then
			umi.Color = DEEP:Lerp(rgb(150, 196, 255), glow * (0.75 + 0.25 * math.sin(os.clock() * 22)))
			umi.Material = glow > 0.35 and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
		-- あの声。近づくほど、近い
		cry -= dt
		if cry <= 0 and not X.foe() and (s == "choba" or s == "rouka" or s == "yudono" or s == "kyaku" or s == "you") then cry = 16 + math.random() * 14; Fx.wail(s == "you" and 0.4 or s == "kyaku" and 0.24 or 0.14, s ~= "you") end
		for i = #okuri, 1, -1 do
			local q = okuri[i]
			q.v += math.clamp(q.to - q.v, -dt / 1.4, dt / 1.4)
			for _, o in q.skin do o.Transparency = q.v end
			q.p:update(dt, q.cf)
			if q.v >= 1 and q.to == 1 then q.p:destroy(); table.remove(okuri, i) end
		end
	end
	function Q.reset()
		for _, q in okuri do q.p:destroy() end
		okuri = {}
		st.lost, st.saw, glow, bolt = 0, "", 0, false
		clear(); Fuda.reset()
	end
	Props.lights()
	return Q
end
