--!strict
-- 七章「覚えていた村」忘れ浜。潮の満ち引き・目を合わせない波江・灯台の合図・光の当たる海坊主
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Umi = require(Shared.Config), require(Shared.Stage), require(Shared.Umi) :: any
local Props, After = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("After")) :: any
local M = C.M
local rgb = Color3.fromRGB
local FIRE = rgb(255, 206, 138)
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.46, tint = Color3.new(0.92, 0.98, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end

	-------------------------------------------------- 海。渡るまでは、満ちて引いてを繰り返す
	-- 船底の名を映す水たまりの下だけ、海をくり抜く（中の四角は、潮が高い時だけ張る）
	local HOLE, ik = 6.8, pt.ike
	local sea = {} :: { any }
	for i, q in { { 0, (ik[2] - HOLE - 350) / 2, 700, ik[2] - HOLE + 350 }, { 0, (ik[2] + HOLE + 350) / 2, 700, 350 - ik[2] - HOLE }, { (ik[1] - HOLE - 350) / 2, ik[2], ik[1] - HOLE + 350, HOLE * 2 }, { (ik[1] + HOLE + 350) / 2, ik[2], 350 - ik[1] - HOLE, HOLE * 2 }, { ik[1], ik[2], HOLE * 2, HOLE * 2 } } do
		local o = Props.water(CFrame.new(Props.at(q[1], q[2], Umi.HIGH)), Vector3.new(q[3], 0.04, q[4]) * M)
		o.Transparency, o.Color, o.Reflectance = 0.12, rgb(44, 58, 64), 0.08
		sea[i] = { o = o, x = q[1], y = q[2] }
	end
	local level = Umi.HIGH
	local wet = Fx.sound("water", nil, 0.14, 0.6, true)

	-------------------------------------------------- 灯台の光。塔の灯りから沖へ伸びる帯と、岩を照らす灯り
	local lamp = Props.at(pt.todai[1], pt.todai[2], pt.todai[3])
	local host = Fx.spot(Vector3.zero)
	host.CFrame = CFrame.identity
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = host, host
	a.WorldPosition = lamp
	local ray = Instance.new("Beam")
	ray.Attachment0, ray.Attachment1, ray.FaceCamera, ray.Segments, ray.LightEmission, ray.LightInfluence = a, b, true, 1, 0.7, 0
	ray.Width0, ray.Width1, ray.Color = 0.8 * M, 9 * M, ColorSequence.new(FIRE)
	ray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.7, 0.82), NumberSequenceKeypoint.new(1, 1) })
	ray.Parent = host
	local head = Instance.new("PointLight")
	head.Color, head.Range, head.Brightness, head.Shadows, head.Parent = FIRE, 40, 2, false, Fx.spot(lamp)
	local pool = Fx.spot(Vector3.zero) -- 灯りは遠くまで届かないので、照らされる所の手前に、もう一つ置く
	local spot = Instance.new("SpotLight")
	spot.Color, spot.Range, spot.Angle, spot.Brightness, spot.Face, spot.Shadows, spot.Parent = FIRE, 60, 44, 0, Enum.NormalId.Front, true, pool
	local turn, power = 0, 0
	local flash = 0 -- 合図を送っている間だけ、強く光る（残りの秒）
	local far = Fx.spot(Props.at(66, 214, 7)) :: any -- 沖の闇で、返事をする灯
	far.Shape, far.Material, far.Color, far.Size, far.Transparency = Enum.PartType.Ball, Enum.Material.Neon, FIRE, Vector3.one * 1.1 * M, 1
	local farLight = Instance.new("PointLight")
	farLight.Color, farLight.Range, farLight.Brightness, farLight.Parent = FIRE, 60, 0, far

	-------------------------------------------------- 波江：近づくと、目をそらす
	local nami: any = nil
	local function stand()
		if nami or not X.models:FindFirstChild("namie") then return end
		nami = { p = X.Puppet.new("namie"), yaw = 0 }
		nami.p:play("idle")
	end
	local function gaze(dt: number, r: BasePart)
		stand()
		if not nami then return end
		local p = Props.at(pt.namie[1], pt.namie[2], Stage.h(pt.namie[2]))
		local v = (r.Position - p) * Vector3.new(1, 0, 1)
		local shy = v.Magnitude < 6 * M
		local want = shy and math.atan2(v.X, v.Z) + 0.9 or math.pi -- いつもは沖を見ている。来た人から、顔を背ける
		nami.yaw += math.clamp((want - nami.yaw + math.pi) % (2 * math.pi) - math.pi, -dt * 1.2, dt * 1.2)
		nami.p:update(dt, CFrame.new(p) * CFrame.Angles(0, nami.yaw, 0))
	end

	-------------------------------------------------- 船底の名：前でじっと立つと、水が静まって、映る
	-- 水の下に、上下を逆にした舟が沈めてある。水が揺れている間は濁らせ、静まると透かす
	local utsuri = {} :: { BasePart }
	for _, k in Stage.data.set.MizuMen do for _, o in X.map:GetChildren() do if o.Name == k and o:IsA("BasePart") then table.insert(utsuri, o) end end end
	for _, n in { "MizuMen", "Fuchi", "Soko", "FuneM", "HobashiraM", "KakutoHiM" } do for _, k in Stage.data.set[n] do for _, o in X.map:GetChildren() do if o.Name == k and o:IsA("BasePart") then o.CastShadow = false end end end end
	local under = Instance.new("PointLight") -- 映った舟を照らす、水の下の灯り
	under.Color, under.Range, under.Brightness, under.Shadows, under.Parent = rgb(196, 214, 224), 26, 0, false, Fx.spot(Props.at(ik[1] - 1.2, ik[2] - 0.8, ik[3] - 1.6))
	local still, seenNa, told = 0, false, false
	local function mizu(dt: number, r: BasePart)
		local s = get("Step")
		local d = (r.Position - Props.at(pt.fune[1], pt.fune[2], 0)) * Vector3.new(1, 0, 1)
		local by = s == "fune" and d.Magnitude < 3.2 * M
		if by and not told then told = true; Fx.sound("water", nil, 0.3, 1.2); Hud.tip("足もとの水が揺れて、何も映らない") end
		local v = r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		if by and v.Magnitude < 1.2 then still = math.min(1, still + dt / 2.6) elseif by then still = math.max(0, still - dt * 2.5) elseif s ~= "todai" then still = math.max(0, still - dt) end
		local a = 0.04 + 0.70 * math.clamp((still - 0.2) / 0.8, 0, 1) ^ 1.4 + (still < 0.9 and by and 0.02 * math.sin(os.clock() * 7) or 0)
		under.Brightness = 1.6 * still
		for _, o in utsuri do if math.abs(o.Transparency - a) > 0.004 then o.Transparency = a end end
		if still >= 1 and by and not seenNa then seenNa = true; look("mizu") end
		if s == "fune" and still < 0.5 then seenNa = false end
	end

	-------------------------------------------------- 調べる物
	add("船底の字を見る", "見る", pt.fune, function()
		Hud.say({ "船底に、白い字が残っている。……逆さで、読めない。", "舟が起きていた頃から、鏡に映したように、書いてある。" })
	end, step("fune"))
	add("波江に声をかける", "話す", pt.namie, function()
		Hud.say({ "浜の長、波江は、こちらを見ない。", "@namie1", "@namie2" }); look("namie")
	end, step("mura"))
	local book = { 6.6, -182.5 } -- 浜の家の前に、開いたままの帳面
	Props.sheet(book[1], book[2], Stage.h(book[2]) + 0.05)
	add("村の帳面を読む", "読む", book, function() Hud.letter("hamacho") end, step("mura", "shio"))
	add("杭と、水面を見る", "見る", pt.shell, function()
		look("kui")
		Hud.menu("杭に、フジツボが付いている", "付いているのは、水に浸かる高さまで。その下は、つるりとしている", {
			{ "今、渡る", function() look("wataru") end },
			{ "もう少し、待つ", function() end },
		})
	end, step("shio"))
	add("灯台に上がる", "上がる", pt.door, function() look("agaru") end, step("todai"))
	add("灯台の灯りを操る", "灯す", pt.door, function() st.keep = not st.keep; Hud.tip(st.keep and "光の担当：見ている方へ、灯りが回る。海坊主を照らし続ける" or "灯りから離れた") end, function() return get("Step") == "boss" and #Players:GetPlayers() > 1 end)
	add("日誌を読む", "読む", pt.nisshi, function() Hud.letter("nisshi"); look("nisshi") end, step("toma", "name"))
	add("くじの箱を見る", "見る", pt.kuji, function()
		Hud.say({ "折った紙が、まだ残っている。……開いても、どれも白い。", "印の付いた一枚だけが、無い。", "壁に、名札の束。村の人数だけ、ある。皆が、引いたのだ。" }); look("kuji")
	end, step("toma", "name"))
	add("灯りを操る", "灯す", pt.hi, function()
		Hud.menu("灯の前に、鉄の板が下りている", "取っ手を引く間だけ、光が沖へ出る", {
			{ "短く、灯す", function() look("hiS") end },
			{ "長く、灯す", function() look("hiL") end },
			{ "手を離す", function() end },
		})
	end, function() return get("Step") == "toma" and #(get("Hi") or "") < 3 end)
	add("灯台を下りる", "下りる", pt.ana, function() look("oriru") end, step("last", "boss"))
	flag("namie", pt.namie, 2.0); flag("shell", pt.shell, 2.2); flag("door", pt.door, 2.3); flag("hi", pt.hi, 1.9); flag("nisshi", pt.nisshi, 1.3); flag("ana", pt.ana, 1.5); flag("fune", pt.fune, 2.0)

	-------------------------------------------------- 語り
	-- 灯りの間：しゃ光の板が上がる間だけ、光が沖へ出る
	local ma = pt.ma
	local room = Props.at(ma[1], ma[2], ma[3] + 1.45)
	local AIM = Vector3.new(-math.sin(math.rad(58)), 0, math.cos(math.rad(58)))
	local function inside(): boolean local s = get("Step"); return s == "toma" or s == "reply" or s == "name" end
	local futa = {} :: { any }
	for _, n in { "Futa", "Hoya" } do for _, k in Stage.data.set[n] do for _, o in X.map:GetChildren() do if o.Name == k and o:IsA("BasePart") then
		if n == "Futa" then table.insert(futa, { o, o.CFrame }) else o.Transparency, o.CastShadow = 0.78, false end
	end end end end
	local raised = 0
	local STEP: { [string]: { string } } = {
		mura = { "漁の村だ。戸口に、人の気配がある。", "……誰も、目を合わせない。" },
		shio = { "沖へ、杭の列が続いている。その間が、道らしい。", "今は、波の下だ。" },
		watari = { "杭の間に、濡れた道が現れた。" },
		funa = { "潮の匂いが、濃くなった。……柄杓の、音がする。" },
		iso = { "水たまりが、内から、膨らんだ。" },
		haka = { "干潟の先に、朽ちた船の影が見える。" },
		fune = { "奥に、伏せたままの舟がある。船底に、字のような物が見える。" },
		todai = { "水の中で、字が、正しい向きに戻った。……「灘吉」。", "岬に、灯台が立っている。灯りは、消えていない。", "……守る者は、もう、いないのに。" },
		toma = { "灯台の中だ。沖の闇が、四方に広がっている。", "机に、日誌が開いてある。茶は、とうに冷めている。" },
		reply = {},
		name = {},
		last = { "灘吉。その名を、沖へ、持っていく。" },
	}
	function Q.step(s: string)
		if STEP[s] and #STEP[s] > 0 then Hud.say(STEP[s]) end
		st.keep = false
		if s == "name" then
			Hud.menu(nil); Hud.look(nil)
			After.memory(function() Hud.say({ "沖に、大きな影がある。", "返事は、あの夜に、届かなかった物だ。", "帳面を開き、名を、寄せてみよう。" }) end)
		elseif s == "boss" then
			Fx.wail(0.5, true)
			task.delay(4.6, function() if get("Step") == "boss" then Hud.title("海坊主", "", 2.4) end end)
			task.delay(8, function() if get("Step") == "boss" then Hud.tip("灯台の光が当たっている間だけ、刃が通る") end end)
			task.delay(13, function() if get("Step") == "boss" then Hud.tip("") end end)
		elseif s == "purge" then Hud.tip("膝をついた海坊主に近づき、最後の一太刀で祓う（斬る）") end
	end
	local function blink(word: string, go: (number) -> ()) -- S は短く、L は長く
		local t = 0
		for i = 1, #word do
			local sec = string.sub(word, i, i) == "S" and 0.35 or 1.1
			task.delay(t, go, sec)
			t += sec + 0.55
		end
	end
	local farOn = 0
	local old: any = nil -- 祓った後に立つ、灘吉の昔の姿
	function Q.warp(c: any) if c == "toma" then Fx.sound("step", nil, 0.5, 0.7); Fx.sound("wind_low", nil, 0.3, 0.8) end end
	function Q.event(k: string, x: any, y: any)
		if k == "k7_shio" then
			if x then Fx.sound("water", nil, 0.7, 0.8)
			else
				Fx.splash(Props.at(0, -149, Umi.level(now())), 1.2); Fx.sound("splash", nil, 0.7, 0.8)
				Hud.say(y >= 2 and { "まだ、深い。", "フジツボの、いちばん下が、水から出るまで待つ。" } or { "足を入れると、波に、押し戻された。" })
			end
		elseif k == "k7_na" then Hud.tip(""); Fx.sound("bell", nil, 0.3, 0.8)
		elseif k == "k7_hi" then flash = x == "S" and 0.35 or 1.1; Fx.sound("stamp", inside() and room or lamp, 0.8, x == "S" and 1.2 or 0.8)
		elseif k == "k7_none" then Hud.say(x >= 2 and { "沖は、黙っている。", "日誌には「灯台より　短・長・短」とあった。" } or { "沖は、黙っている。……合図が、違う。" })
		elseif k == "k7_reply" then
			Hud.say({ "沖の闇で、灯りが、瞬いた。", "……長く。短く。長く。" })
			blink("LSL", function(sec: number) farOn = sec; Fx.sound("bell", far.Position, 0.35, 0.6) end)
		elseif k == "k7_lit" and get("Step") == "boss" then
			if x then Fx.sound("bell", nil, 0.22, 0.75); st.litN = (st.litN or 0) + 1; if st.litN <= 3 then Hud.tip("光が当たった。いまだ、斬り込め") end
			elseif (st.litN or 0) <= 3 then Hud.tip("光が外れた。刃が通らない。躱して待つ") end
			task.delay(2.4, function() if st.litN and st.litN <= 4 then Hud.tip("") end end)
		end
	end
	function Q.open()
		task.delay(4.5, function() if get("Step") == "start" and phase() == "path" then Hud.say({ "国でただ一つ、名を、忘れなかった村だという。" }) end end)
	end
	function Q.win()
		-- 灯籠の火が残り、灘吉の、昔の姿が立つ。頭を下げて、薄れて消える
		local r = X.root()
		if r and X.models:FindFirstChild("nadakichi") then
			local x, y = -r.Position.X / M, r.Position.Z / M
			y = y > 38 and y - 3.4 or y + 3.4 -- 沖の側。岩の先では、手前に
			x = math.clamp(x, -1.8, 1.8)
			local p = X.Puppet.new("nadakichi")
			local at = Props.at(x, y, Stage.h(y))
			local skin = {}
			for _, o in p.model:GetDescendants() do if o:IsA("MeshPart") then table.insert(skin, o); o.Transparency = 1 end end
			local o = Fx.spot(at + Vector3.new(0, 1 * M, 0))
			local g = Instance.new("PointLight")
			g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = FIRE, 5 * M, 0, false, o
			p:play("idle")
			old = { p = p, at = at, skin = skin, light = g, spot = o, v = 1, to = 0 }
			task.delay(10.4, function() if old then old.p:play("bow", { restart = true, fade = 0.3 }) end end)
			task.delay(15.0, function() if old then old.to = 1; for i = 0, 5 do Fx.motes("ash", old.at + Vector3.new(0, (0.3 + i * 0.26) * M, 0), Vector3.yAxis, 1) end end end)
		end
		Hud.say({ "灯籠の火が、静かに、小さくなった。", "@nada6", "@nanashi25", "灯台の灯りが、沖を、ひとめぐりする。" })
		task.wait(18.5)
	end

	-------------------------------------------------- 道しるべ
	local function known(): boolean return table.find(string.split(get("Clues") or "", ","), "nisshi") ~= nil end
	local function high(): boolean local q = X.root and X.root(); return q ~= nil and q.Position.Z > 120 * M end
	function Q.frame()
		local on = {} :: { [string]: string }
		if phase() == "path" then
			local s = get("Step")
			if s == "boss" then if #Players:GetPlayers() > 1 and get("Keeper") ~= true then on.door = "灯り" end
			elseif not X.foe() then
				if s == "mura" then on.namie = "波江" elseif s == "shio" then on.shell = "杭" elseif s == "fune" then on.fune = "伏せた舟" elseif s == "todai" then on.door = "灯台"
				elseif s == "toma" then if not known() then on.nisshi = "日誌" else on.hi = "灯り" end
				elseif (s == "last" or s == "boss") and high() then on.ana = "下りる" end
			end
		end
		for k, f in flags do f.set(on[k]) end
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("忘れ浜", "村へ入る")
		elseif s == "mura" then Hud.guide("無言の漁村", "浜の長に、声をかける")
		elseif s == "shio" then Hud.guide("潮の道", late > 50 and "水面が、フジツボの下端まで下がった時に渡る" or "浜の杭を調べる")
		elseif s == "watari" then Hud.guide("潮の道", "杭の間を、沖へ進む")
		elseif s == "haka" then Hud.guide("干潟", "朽ちた船の方へ進む")
		elseif s == "fune" then Hud.guide("船底の名", late > 60 and "舟の前の水たまりで、動かずに待つ" or late > 30 and "水が揺れている。静まれば、何かが映る" or "伏せた舟を調べる")
		elseif s == "todai" then Hud.guide("返事のない灯", "灯台に上がる")
		elseif s == "toma" then Hud.guide("返事のない灯　" .. #(get("Hi") or "") .. " / 3", late > 90 and "短・長・短の順に、灯す" or known() and "日誌の通りに、沖へ合図を送る" or "日誌を読む")
		elseif s == "name" then Hud.guide("名寄せ", late > 120 and "灯台守の灘吉。くじを引いた村の全員。すべての船が、帰ること" or "帳面を開き、三つの欄を埋める")
		elseif s == "last" then Hud.guide("沖の岩", high() and "灯台を下りる" or "灯台の先の、岩へ渡る")
		else Hud.guide(nil) end
	end
	local sent = 0
	function Q.tick(r: BasePart, dt: number)
		-- 潮
		local want = get("Water") == "low" and Umi.LOW or Umi.level(now())
		level += math.clamp(want - level, -dt * 0.5, dt * 0.5)
		local top = level + math.sin(os.clock() * 0.6) * 0.012
		for _, q in sea do q.o.CFrame = CFrame.new(Props.at(q.x, q.y, top)) end
		sea[5].o.Transparency = level > ik[3] - 0.05 and 0.12 or 1
		wet.Volume = 0.12 + 0.05 * math.sin(os.clock() * 0.5)
		gaze(dt, r)
		if old then
			old.v += math.clamp(old.to - old.v, -dt / 1.4, dt / 1.4)
			for _, o in old.skin do o.Transparency = old.v end
			old.light.Brightness = 2.4 * (1 - old.v)
			local v = (r.Position - old.at) * Vector3.new(1, 0, 1)
			old.p:update(dt, v.Magnitude > 0.5 and CFrame.lookAt(old.at, old.at + v) or CFrame.new(old.at))
			if old.v >= 1 and old.to == 1 then old.p:destroy(); old.spot:Destroy(); old = nil end
		end
		mizu(dt, r)
		-- 光
		local s = get("Step")
		local fight = s == "boss" or s == "purge"
		flash = math.max(0, flash - dt); farOn = math.max(0, farOn - dt)
		turn += ((fight and get("Beam") or 14 * math.sin(os.clock() * 0.22)) - turn) * math.min(1, dt * 6)
		power += ((fight and 1 or flash > 0 and 1.5 or inside() and 0 or 0.4) - power) * math.min(1, dt * 9)
		local q = math.rad(turn)
		local dir = Vector3.new(-math.sin(q), 0, math.cos(q)) -- 向きは塔から見た沖。x は左右が逆
		local foot = Vector3.new(lamp.X, Stage.y(44 * M) + 1.5 * M, lamp.Z) + dir * 60 * M
		if inside() then a.WorldPosition, b.WorldPosition = room + AIM * 0.5 * M, room + AIM * 60 * M else a.WorldPosition, b.WorldPosition = lamp, foot end
		ray.Width0, ray.Width1 = (inside() and 0.35 or 0.8) * M, 9 * M
		raised += ((flash > 0 and 1 or 0) - raised) * math.min(1, dt * 14)
		for _, q in futa do q[1].CFrame = q[2] + Vector3.new(0, 0.42 * M * raised, 0) end
		ray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(1 - 0.55 * power, 0, 1)), NumberSequenceKeypoint.new(0.7, math.clamp(1 - 0.18 * power, 0, 1)), NumberSequenceKeypoint.new(1, 1) })
		head.Brightness = 1 + 3 * power
		pool.CFrame = CFrame.lookAt(foot - dir * 14 * M + Vector3.new(0, 7 * M, 0), foot)
		spot.Brightness = fight and 5 or 0
		far.Transparency, farLight.Brightness = farOn > 0 and 0 or 1, farOn > 0 and 5 or 0
		-- 光の担当：見ている方を、灯台へ伝える
		if st.keep then
			local d = Props.at(pt.door[1], pt.door[2], 0) - r.Position
			if s ~= "boss" or Vector3.new(d.X, 0, d.Z).Magnitude > 4.5 * M then st.keep = false; Hud.tip("")
			elseif os.clock() - sent > 0.2 then
				sent = os.clock()
				local v = workspace.CurrentCamera.CFrame.LookVector
				look(string.format("beam:%.1f", math.deg(math.atan2(-v.X, v.Z))))
			end
		end
	end
	function Q.reset()
		if old then old.p:destroy(); old.spot:Destroy(); old = nil end
		st.keep, st.litN = false, 0; flash, farOn = 0, 0 end
	Props.lights()
	return Q
end
