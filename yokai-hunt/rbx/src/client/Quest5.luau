--!strict
-- 五章「知らぬが花」灯籠の花街。落ちた提灯・五つの座布団と四つの影・雪の映る鏡・告げるか、黙るか
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Props, After = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("After")) :: any
local M = C.M
local RED = Color3.fromRGB(255, 104, 56)
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.20, tint = Color3.new(1, 0.97, 0.95) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end

	-------------------------------------------------- 動く物。舞台に置いてある部品を、名で借りる
	local map = X.map
	local function grab(...): { BasePart }
		local l = {}
		for _, n in { ... } do for _, k in Stage.data.set[n] or { n } do for _, o in map:GetChildren() do if o.Name == k and o:IsA("BasePart") then table.insert(l, o) end end end end
		return l
	end
	local function veil(l: { BasePart }, v: number) for _, o in l do if o.Transparency ~= v then o.Transparency = v end end end
	local ochi, dark, snow, kage = grab("Ochi"), grab("OkaK"), grab("OkaY"), { grab("Kage1"), grab("Kage2"), grab("Kage3"), grab("Kage4") }
	local kbase = {}
	for i, l in kage do for _, o in l do kbase[o] = { o.CFrame, i } end end
	-- 落ちた提灯の、戻る先
	local hung = Props.make({ "OchiPlank", "OchiShoji" })
	hung.set(Props.cf(pt.hookz[1], pt.hookz[2], pt.hookz[3]))
	local lit = Fx.spot(Props.at(pt.hookz[1], pt.hookz[2], pt.hookz[3] + 0.2))
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Parent = RED, 22, 0, lit
	-- 手に持った灯
	local hand = Fx.spot(Vector3.zero)
	local flame = Instance.new("PointLight")
	flame.Color, flame.Range, flame.Brightness, flame.Parent = Color3.fromRGB(255, 170, 92), 18, 0, hand
	local wisp = Fx.embers(hand, Color3.fromRGB(255, 160, 84), 0)
	-- 鏡の雪
	local frost = Fx.spot(Props.at(0, 40.6, 2))
	local cold = Instance.new("PointLight")
	cold.Color, cold.Range, cold.Brightness, cold.Parent = Color3.fromRGB(176, 208, 236), 26, 0, frost
	local fall = Fx.snow(frost, Vector3.new(6, 3.4, 5) * M, 0)
	local sky = Fx.spot(Vector3.zero)
	local flakes = Fx.snow(sky, Vector3.new(26, 0.4, 26) * M, 0)

	local function place(dt: number)
		local l, s = get("Light") or 0, get("Step")
		veil(ochi, l == 0 and 0 or 1)
		hung.fade(l == 2 and 0 or 1)
		local on = l == 2 and math.clamp((now() - (get("LightAt") or -99)) / 1.6, 0, 1) or 0
		glow.Brightness += (on * (2.3 + 0.3 * math.noise(os.clock() * 5, 3)) - glow.Brightness) * math.min(1, dt * 4)
		flame.Brightness += ((l == 1 and 1.7 + 0.4 * math.noise(os.clock() * 6, 9) or 0) - flame.Brightness) * math.min(1, dt * 5)
		wisp.Rate = l == 1 and 14 or 0
		local open = get("Snow") == true
		local u = open and math.clamp((now() - (get("SnowAt") or -99) - 0.6) / 2.2, 0, 1) or 0
		veil(dark, u >= 0.5 and 1 or 0); veil(snow, u >= 0.5 and 0 or 1)
		cold.Brightness, fall.Rate = u * 2.4, u > 0.3 and 26 or 0
		-- 障子の影は、三味線に合わせて、わずかに揺れる。志乃が話し始めると、うつむく
		local still = s == "talk" or s == "mirror"
		for o, b in kbase do
			local t = os.clock() * 0.8 + b[2] * 1.9
			o.CFrame = b[1] * CFrame.Angles(0, 0, math.sin(t) * (still and 0.004 or 0.022)) * CFrame.new(math.sin(t * 0.7) * 0.05, still and -0.12 or 0, 0)
		end
	end

	-------------------------------------------------- 調べる物
	add("落ちた提灯を見る", "見る", pt.fall, function()
		Hud.say(has("fall") and { "まだ、芯に、火が残っている。", "縄は、通りの奥へ、伸びていた。" } or { "通りの提灯は、どれも灯っている。これだけが、落ちて、消えかけている。", "切れた縄の先は、大門ではなく、奥の揚屋へ伸びている。", "……芯の火を、移し取った。" })
		look("fall"); Fx.sound("rustle", nil, 0.6, 1.1)
	end, function() return get("Step") == "lamp" and get("Light") == 0 and get("Wave") == 0 end)
	for _, q in { { "h1", "茶屋の軒へ灯を掛ける" }, { "h2", "小間物屋の軒へ灯を掛ける" }, { "hook", "揚屋の軒へ灯を掛ける" } } do
		add(q[2], "掛ける", pt[q[1]], function() look(q[1]) end, function() return get("Step") == "lamp" and get("Light") == 1 and get("Wave") == 0 end)
		flag(q[1], pt[q[1]], 2.5)
	end
	add("揚屋へ入る", "入る", pt.door, function() Fx.sound("creak", nil, 0.8, 0.9); look("door") end, step("door"))
	add("置かれた三味線を見る", "見る", pt.sham, function() look("sham"); Fx.sound("sham1", Props.at(pt.sham[1], pt.sham[2], 0.8), 0.7); Hud.letter("fuda") end, step("inn"))
	add("奥の座敷へ進む", "進む", pt.hallOut, function()
		if not has("sham") then Hud.say({ "舞台の上に、三味線が、一棹、残されている。", "……弦に、紙が挟んである。" }) return end
		Fx.sound("creak", nil, 0.7, 0.9); look("hallOut")
	end, step("inn"))
	add("障子の影を見る", "見る", { 0, -11.4 }, function()
		look("kage")
		Hud.say({ "障子の向こうに、灯り。客の影が、映っている。", "一つ、二つ、三つ、四つ。……座布団は、五つある。" })
	end, function() return get("Step") == "guest" and not has("kage") end)
	add("鉄瓶の茶を注ぐ", "注ぐ", pt.kettle, function() look("kettle"); Fx.sound("water", nil, 0.5, 1.4); Hud.say({ "湯呑みに、熱い茶を、一杯。", "……誰に、出そうか。" }) end, function() return get("Step") == "guest" and get("Tea") == 0 end)
	for i = 1, 5 do
		add("この席に、茶を出す", "出す", pt["seat" .. i], function() look("seat" .. i) end, function() return get("Step") == "guest" and get("Tea") == 1 end)
	end
	add("廊下へ出る", "出る", pt.roomOut, function() Fx.sound("creak", nil, 0.7, 1); look("roomOut") end, function()
		return get("Step") == "mirror" and not Hud.talking()
	end)
	for i = 1, 8 do
		add("鏡を覗く", "覗く", pt["mir" .. i], function() look("mir" .. i) end, function() return get("Step") == "mirror" end)
	end
	add("雪の映る鏡へ、踏み入る", "入る", pt.oka, function() Fx.sound("sho", nil, 0.5, 1.3); look("oka") end, step("snow"))
	add("縁側の文を読む", "読む", pt.tea, function() look("fumi"); Hud.letter("fumi") end, step("name", "last"))
	add("椿の下の人に、声を掛ける", "話す", pt.call, function()
		Hud.menu("志乃は、迎えを待っている", "迎えに来ると言った人は、もう、来ない", {
			{ "もう、待たなくていいと、告げる", function() look("tell1") end },
			{ "何も言わず、三味線を聴く", function() look("tell2") end },
			{ "まだ、声を掛けない", function() end },
		})
	end, step("last"))
	flag("fall", pt.fall, 1.3); flag("door", pt.door, 2.4); flag("sham", pt.sham, 1.5); flag("hallOut", pt.hallOut, 2.4); flag("kage", { 0, -10.2 }, 2.5); flag("kettle", pt.kettle, 1.5)
	flag("seat", { 0, -13 }, 1.3); flag("roomOut", pt.roomOut, 2.2); flag("oka", pt.oka, 2.6); flag("fumi", pt.tea, 1.6); flag("call", pt.call, 2.0)
	Props.glint(pt.sham[1] - 2.1, pt.sham[2], 0.9); Props.glint(pt.tea[1] + 0.3, pt.tea[2], 0.9)

	-------------------------------------------------- 椿の下で弾く、志乃（戦いの前まで）
	local shino: any = nil
	local SEAT = { guest = { pt.seat3[1], pt.seat3[2], 0, 180 }, name = { 0, 111.4, 0, 180 } }
	local function stand(s: string?)
		local want = (s == "talk" or s == "mirror" and get("Snow") ~= true) and SEAT.guest or (s == "last" or s == "down") and SEAT.name or nil
		if want and not shino and X.models:FindFirstChild("shino") then
			local p = X.Puppet.new("shino")
			p:play("idle")
			shino = { p = p, v = 1, skin = {} }
			for _, o in p.model:GetDescendants() do if o:IsA("MeshPart") then table.insert(shino.skin, o); o.Transparency = 1 end end
		end
		if shino then
			if want then shino.at = Props.cf(want[1], want[2], want[3], want[4]) end
			shino.to = want and 0 or 1
		end
	end
	local function pose(clip: string) if shino then shino.p:play(clip, { restart = true, fade = 0.3 }) end end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		street = { "霧が、ない。……灯りが、夜の底まで、続いている。", "人の声はする。なのに、通りには、誰もいない。" },
		lamp = { "提灯の一つが、落ちている。" },
		shami = {},
		door = { "三味線の音が、やんだ。", "揚屋の戸が、開いている。" },
		hall = { "金の襖。並んだ膳。……湯気が、まだ、立っている。" },
		oboro = {},
		inn = { "車は、迎えに来た客を、もう何年も、乗せていない。", "舞台の上に、三味線が残っている。" },
		guest = { "奥の座敷。座布団が、五つ。", "どこからか、声がする。「客は、四人ですよ」。" },
		mirror = { "志乃の姿が、薄れて、消えた。", "廊下の向こうが、冷たく光っている。" },
		snow = { "いちばん奥の鏡に、雪が、降り始めた。" },
		last = { "椿の木の下で、誰かが、三味線を弾いている。", "……志乃。その名を、持っていこう。" },
	}
	function Q.step(s: string)
		if STEP[s] and #STEP[s] > 0 then Hud.say(STEP[s]) end
		stand(s)
		if s == "talk" then pose("talk"); Hud.say({ "@shino1", "@shino2", "@shino3" })
		elseif s == "name" then
			Hud.look(nil)
			After.memory(function() Hud.say({ "街の者は、みな知っていた。知っていて、本人にだけ、言わなかった。", "帳面を開き、名を、寄せてみよう。" }) end)
		elseif s == "boss" then Fx.wail(0.55, true); st.raged, st.veils = false, 0; task.delay(5.6, function() if get("Step") == "boss" then Hud.title("骨女", "", 2.4) end end)
		elseif s == "purge" then Hud.tip("膝をついた骨女に近づき、最後の一太刀で祓う（斬る）"); task.delay(1.2, function() if get("Step") == "purge" then Hud.say({ "@shino9" }) end end) end
	end
	function Q.warp(c: any)
		if c == "hall" then Fx.sound("sham2", nil, 0.3, 0.8)
		elseif c == "mirror" then Hud.say({ "両側に、鏡台が並ぶ廊下。……鏡が、八枚。", "どれか一枚だけ、違う物を、映している。" })
		elseif c == "garden" then Fx.sound("wind_low", nil, 0.3, 1.2) end
	end
	function Q.event(k: string, a: any, b: any, c: any)
		if k == "lamp" then
			if a == 0 then
				Fx.sound("rustle", nil, 0.8, 0.7); Fx.motes("soot", hand.Position, Vector3.yAxis, 1)
				Hud.say(c >= 2 and { "また、消えた。……縄が伸びていた先は、ここではない。", "落ちた場所から、縄をたどれば、奥の揚屋に着く。" } or { "掛けたとたん、灯が、ふっと消えた。", "……ここの提灯では、ない。" })
			elseif a == 2 then
				local p = lit.Position
				Fx.sound("bell", p, 0.5, 1.2); Fx.motes("ember", p, Vector3.yAxis, 0.6)
				Hud.say({ "揚屋の軒に、灯が戻った。", "通りの奥で、三味線が、鳴り始める。" })
				for i = 0, 5 do task.delay(1.4 + i * 0.62, function() Fx.sound("sham" .. (i % 3 + 1), Props.at(0, -132, 2), 0.7) end) end
			end
		elseif k == "tea" then
			if a then
				Fx.sound("furin", nil, 0.4, 0.9)
				Hud.say({ "この席の湯呑みだけ、空のままだった。", "影のない席に、茶を置く。……湯気が、人の形に、揺れた。" })
			else Hud.say(b >= 2 and { "ここにも、もう、茶が出ている。", "障子の影は、四つ。影の映らない席が、一つだけある。" } or { "湯呑みは、もう満ちている。", "……この客は、数に入っている。" }) end
		elseif k == "glass" then
			if a then
				Fx.sound("sho", nil, 0.5, 1.5)
				Hud.say({ "この鏡の中にだけ、雪が降っている。", "……背中の方から、冷たい風が来る。" })
			else Fx.sound("furin", nil, 0.14, 1.5); Hud.tip("白い布の顔が、映っているだけだ"); task.delay(2, function() Hud.tip("") end) end
		elseif k == "told" then
			pose(a == 1 and "look" or "bow")
			Hud.say(a == 1 and { "@nanashi17", "@shino5" } or { "黙って、隣に座り、終わりまで聴いた。", "@nanashi18", "@shino6" })
		elseif k == "veil" then
			st.veils = (st.veils or 0) + 1
			Hud.tip(st.veils == 1 and "姿が消えた。雪に付く足あとと、三味線の音を追って、斬れ" or "足あとを追って、斬れ")
			task.delay(6, function() Hud.tip("") end)
		elseif k == "ambush" then Hud.tip("")
		elseif k == "bare" then
			Fx.hit(1.2); Hud.flash(Color3.fromRGB(226, 236, 246), 0.45); Fx.sound("break", nil, 0.9)
			Hud.tip("打掛が裂けた。いまだ、斬り込め"); task.delay(4, function() Hud.tip("") end)
		end
	end
	function Q.open()
		task.delay(4.5, function() if get("Step") == "start" and phase() == "path" then Hud.say({ "灯籠の花街。夜通し、灯りの消えない街。", "迎えを待つ者が、ここには、大勢いたという。" }) end end)
	end
	function Q.win()
		Hud.say({ "@shino10", "@nanashi16", "@shino11" })
		task.wait(15)
	end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		if phase() == "path" and not X.foe() then
			local s = get("Step")
			if s == "lamp" and get("Wave") == 0 then
				if get("Light") == 0 then on.fall = "落ちた提灯" else on.h1, on.h2, on.hook = "空いた軒", "空いた軒", "空いた軒" end
			elseif s == "door" then on.door = "揚屋の戸"
			elseif s == "inn" then if has("sham") then on.hallOut = "奥の座敷" else on.sham = "三味線" end
			elseif s == "guest" then
				if not has("kage") then on.kage = "障子の影" end
				if get("Tea") == 0 then on.kettle = "鉄瓶" elseif get("Tea") == 1 then on.seat = "五つの席" end
			elseif s == "mirror" and not Hud.talking() then on.roomOut = "廊下"
			elseif s == "snow" then on.oka = "雪の鏡"
			elseif s == "name" then on.fumi = "縁側の文"
			elseif s == "last" then on.call = "椿の下"
			end
		end
		for k, f in flags do f.set(on[k]) end
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("灯籠の花街", "大門から、通りを奥へ進む")
		elseif s == "lamp" and get("Wave") == 0 then Hud.guide("消えた提灯", get("Light") == 0 and "落ちた提灯を調べる" or late > 60 and "縄が伸びていたのは、奥の揚屋。その軒へ、灯を掛ける" or "切れた縄をたどり、元の軒へ、灯を戻す")
		elseif s == "door" then Hud.guide("揚屋", "開いた戸から、中へ入る")
		elseif s == "hall" then Hud.guide("大広間", "膳の間を、奥へ進む")
		elseif s == "inn" then Hud.guide("大広間", has("sham") and "奥の座敷へ進む" or "舞台の三味線を調べる")
		elseif s == "guest" then Hud.guide("五人の客", get("Tea") == 0 and "鉄瓶の茶を、一杯注ぐ" or late > 80 and "障子に影が映らないのは、真ん中の席" or late > 40 and "影は四つ。湯呑みの空いている席が、一つ" or "まだ茶の出ていない席を探し、茶を出す")
		elseif s == "mirror" then Hud.guide("鏡の間", late > 70 and "右側の、三枚目の鏡を覗く" or "一枚だけ違う鏡を、探して覗く")
		elseif s == "snow" then Hud.guide("鏡の間", "雪の映る、奥の大きな鏡へ")
		elseif s == "name" then Hud.guide("名寄せ", late > 150 and "三味線弾きの志乃。黙っていた街の皆。待たなくてよいと、告げられること" or late > 70 and "街の誰もが、本人にだけ、言わなかった事がある" or "帳面を開き、三つの欄を埋める")
		elseif s == "last" then Hud.guide("雪の中庭", "椿の下の人に、声を掛ける")
		else Hud.guide(nil) end
	end
	local wind = Fx.sound("wind_low", nil, 0.05, 1.0, true)
	local far = Fx.sound("fue", nil, 0, 0.92, true) -- 遠い座敷の、笛と三味線
	local pluck = 0
	function Q.tick(r: BasePart, dt: number)
		place(dt)
		local y = r.Position.Z / M
		hand.Position = r.Position + r.CFrame.RightVector * 1.5 + r.CFrame.LookVector * 1.2 + Vector3.new(0, 0.7, 0)
		local garden = y > 70
		sky.Position = Vector3.new(r.Position.X, 10 * M, r.Position.Z)
		flakes.Rate = garden and 90 or 0
		wind.Volume = garden and 0.16 or 0.03
		far.Volume += ((y < -110 and not X.foe() and 0.16 or y < -35 and y > -100 and 0.05 or 0) - far.Volume) * math.min(1, dt)
		if shino then
			shino.v = shino.v + math.clamp(shino.to - shino.v, -dt / 1.1, dt / 1.4)
			for _, o in shino.skin do o.Transparency = shino.v end
			shino.p:update(dt, shino.at)
			if shino.v >= 1 and shino.to == 1 then shino.p:destroy(); shino = nil end
		end
		pluck -= dt
		if get("Step") == "last" and pluck <= 0 then pluck = 1.1 + math.random() * 1.3; Fx.sound("sham" .. math.random(1, 3), Props.at(0, 111, 1), 0.55, 0.94 + math.random() * 0.1) end
		for _, m in X.Mobs.list do
			if m.kind == "honeonna" and m.alive and not st.raged and m.hp > 0 and m.hp < m.o:GetAttribute("Max") * 0.5 then st.raged = true; Hud.say({ get("Told") == 2 and "@shino8" or "@shino7" }) end
		end
	end
	function Q.reset() st.raged, st.veils = false, 0; stand(nil) end
	Props.lights(); Props.lamps(); place(0)
	return Q
end
