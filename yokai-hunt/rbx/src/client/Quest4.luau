--!strict
-- 四章「糸の家」蚕の谷。桑畑の札・巣の縦糸・途切れた反物・重ね書きの願い書・天井の影
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Props, After = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("After")) :: any
local M = C.M
local HI = { hi1 = "亀甲", hi2 = "鶴", hi3 = "青海波" }
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.48, tint = Color3.new(0.95, 0.98, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end
	local room = step("loom", "doll", "wish", "name", "last")

	-------------------------------------------------- 動く物
	local shuttle: { [string]: any } = {}
	for k in HI do shuttle[k] = Props.make({ "HiTorii", "HiIto" }) end
	local crane = Props.make({ "CraneClothTan" })
	local lamp = Fx.spot(Props.at(pt.andon[1], pt.andon[2], 0.55))
	local flame = Instance.new("PointLight")
	flame.Color, flame.Range, flame.Brightness, flame.Parent = Color3.fromRGB(255, 176, 96), 15, 0, lamp
	local function place()
		for k in HI do
			local p = pt[k]
			if k == "hi2" and (get("Crane") or 0) > 0 then shuttle[k].set(Props.cf(pt.peg3[1], pt.peg3[2], pt.peg3[3])); shuttle[k].fade(0)
			else shuttle[k].set(Props.cf(p[1], p[2], p[3])); shuttle[k].fade(has(k) and 1 or 0) end
		end
		-- 鶴の反物：杼が掛かると、上から一段ずつ、織られていく
		local on = (get("Crane") or 0) > 0
		local u = on and math.clamp((now() - (get("CraneAt") or -99) - 0.8) / 4.6, 0, 1) or 0
		crane.fade(on and u > 0.01 and 0 or 1)
		if on then
			local b = Stage.data.mesh.CraneClothTan
			for _, q in crane.list do
				local full = Vector3.new(b[5], b[7], b[6]) * M
				q[1].Size = Vector3.new(full.X, math.max(0.05, full.Y * u), full.Z)
				q[1].CFrame = Props.cf(pt.crane[1], pt.crane[2], pt.crane[3], pt.crane[4]) * q[2] * CFrame.new(0, full.Y * (1 - u) / 2, 0)
			end
		end
	end

	-------------------------------------------------- 調べる物
	add("地蔵に手を合わせる", "拝む", pt.jizo, function() look("jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "桑畑の入り口の、小さな地蔵。赤い糸が、一巻き、供えてある。" }) end)
	for _, q in { { "soba", "一本目の、桑の札。", "「祖母　まつ」。名の下に、麻の葉の柄。" }, { "haha", "二本目の、桑の札。", "「母　はな」。名の下に、鱗の柄。" }, { "kinu", "三本目の札だけ、名が、塗りつぶされている。", "柄は、鶴。……墨は、まだ指に付く。" } } do
		add("桑の木の札を見る", "見る", pt[q[1]], function()
			look(q[1])
			local n = 1
			for _, k in { "soba", "haha", "kinu" } do if k ~= q[1] and has(k) then n += 1 end end
			if n >= 3 then Hud.letter("kuwa") else Hud.say({ q[2], q[3] }) end
		end, step("start", "field"))
		flag(q[1], pt[q[1]], 1.7)
	end
	add("家へ入る", "入る", pt.door, function() Fx.sound("creak", nil, 0.8, 0.9); look("door") end, step("house"))
	add("杼を取る", "取る", pt.hi2, function() look("hi2"); Fx.sound("paper", nil, 0.7, 0.8); Hud.say({ "籠の底に、機織りの杼。糸を通す、舟の形の道具だ。", "握る所に、鶴が彫ってある。" }) end, function() return get("Step") == "stair" and not has("hi2") end)
	add("奥の戸を開ける", "開ける", pt.kuraOut, function()
		if not has("hi2") then Hud.say({ "……東の棚の下に、籠が一つ。何か、光っている。" }) return end
		Fx.sound("creak", nil, 0.8, 0.8); look("kuraOut")
	end, step("stair"))
	add("杼を取る", "取る", pt.hi1, function() look("hi1"); Fx.sound("paper", nil, 0.7, 0.8); Hud.say({ "亀甲の柄の、杼。" }) end, function() return get("Step") == "loom" and not has("hi1") end)
	add("杼を取る", "取る", pt.hi3, function() look("hi3"); Fx.sound("paper", nil, 0.7, 0.8); Hud.say({ "青海波の柄の、杼。" }) end, function() return get("Step") == "loom" and not has("hi3") end)
	add("長い反物を見る", "見る", pt.cloth, function() look("cloth"); Hud.letter("cloth") end, room)
	add("一つ目の機を見る", "見る", pt.loom1, function() Hud.say({ "一つ目の機。織りかけの柄は、麻の葉。", "腰掛けは、浅くすり減っている。" }) end, room)
	add("二つ目の機を見る", "見る", pt.loom2, function() Hud.say({ "二つ目の機。織りかけの柄は、鱗。" }) end, room)
	add("三つ目の機を見る", "見る", pt.loom3, function() Hud.say((get("Crane") or 0) > 0 and { "三つ目の機に、鶴が、戻っている。" } or { "三つ目の機だけ、糸も、布もない。", "なのに、腰掛けは、いちばん深く、すり減っている。" }) end, room)
	add("杼を掛ける所を見る", "見る", pt.peg, function()
		if (get("Crane") or 0) > 0 then Hud.say({ "三つの杼が、そろっている。麻の葉、鱗、鶴。" }) return end
		if get("Step") ~= "loom" or get("Wave") ~= 0 then return end
		local list = {}
		for i, k in { "hi1", "hi2", "hi3" } do if has(k) then table.insert(list, { HI[k] .. "の杼を掛ける", function() look("peg" .. i) end }) end end
		table.insert(list, { "まだ、掛けない", function() end })
		Hud.menu("空いた釘が、一つ", "掛かっているのは、麻の葉と、鱗", list)
	end, room)
	add("行灯に火を入れる", "灯す", pt.andon, function() look("andon"); Fx.sound("rustle", nil, 0.6, 1.2) end, function() return get("Step") == "wish" and not get("Lamp") end)
	local seen = false
	add("願い書を見る", "見る", pt.desk, function()
		if get("Step") ~= "wish" then Hud.letter("wish") return end
		if not get("Lamp") then Hud.say({ "「この家より　一人」。その下に、名が一つ。", "……墨が、妙に厚い。暗くて、読めない。" }) return end
		if not seen then seen = true; Hud.letter("wish") return end
		Hud.menu("先に書かれた名は", "灯りに透かすと、名が二つ、重なって見える", {
			{ "先に「きぬ」、後から「いと」", function() look("wish1") end },
			{ "先に「いと」、後から「きぬ」", function() look("wish2") end },
			{ "もう一度、読む", function() Hud.letter("wish") end },
		})
	end, step("wish", "last")) -- 名寄せの間は、机のそばでも帳面が開く
	add("はしごを上る", "上る", pt.ladder, function() Fx.sound("creak", nil, 0.8, 1); look("ladder") end, step("last"))
	flag("door", pt.door, 2.2); flag("hi2", pt.hi2, 1.2); flag("kuraOut", pt.kuraOut, 2.0); flag("hi1", pt.hi1, 1.3); flag("hi3", pt.hi3, 1.2)
	flag("cloth", pt.cloth, 2.3); flag("peg", pt.peg, 2.3); flag("andon", pt.andon, 1.3); flag("desk", pt.desk, 1.2); flag("ladder", pt.ladder, 2.1)
	Props.glint(pt.desk[1] + 0.3, pt.desk[2], 0.8); Props.glint(pt.hi2[1], pt.hi2[2], 0.6)

	-------------------------------------------------- 巣：縦糸の上だけを、歩ける
	local spokes = {}
	for i = 1, 12 do spokes[i] = pt["spoke" .. i] end
	local WC = pt.web
	local function inside(x: number, y: number): boolean -- 糸の張られた谷の上か
		local c = false
		local j = 12
		for i = 1, 12 do
			local a, b = spokes[i], spokes[j]
			if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then c = not c end
			j = i
		end
		return c
	end
	local function firm(x: number, y: number): boolean
		if (x - WC[1]) ^ 2 + (y - WC[2]) ^ 2 < 1.9 ^ 2 or not inside(x, y) then return true end
		for i = 1, 12 do
			local s = spokes[i]
			if s[3] == 1 then
				local dx, dy = s[1] - WC[1], s[2] - WC[2]
				local l = math.sqrt(dx * dx + dy * dy)
				local along = ((x - WC[1]) * dx + (y - WC[2]) * dy) / l
				if along > 0 and math.abs((x - WC[1]) * dy - (y - WC[2]) * dx) / l < 0.85 then return true end
				if along > l - 1.3 and (x - s[1]) ^ 2 + (y - s[2]) ^ 2 < 1.7 ^ 2 then return true end
			end
		end
		return false
	end
	Q.firm = firm
	local caught, back, told, falls = 0, nil :: CFrame?, 0, 0
	local function net(r: BasePart, dt: number)
		local x, y = -r.Position.X / M, r.Position.Z / M
		if y > -84 or y < -125 then st.sticky, caught, back = nil, 0, nil return end
		if firm(x, y) then
			caught = math.max(0, caught - dt * 1.6)
			st.sticky = nil
			if caught == 0 then back = r.CFrame end
		else
			if caught == 0 then
				Fx.sound("rustle", nil, 0.7, 1.4)
				if os.clock() - told > 7 then told = os.clock(); Hud.tip("糸が、足に粘りつく"); task.delay(2.4, function() Hud.tip("") end) end
			end
			caught += dt / 1.5
			st.sticky = 0.36
			if math.random() < dt * 9 then Fx.motes("ash", r.Position - Vector3.new(0, 2.6, 0), Vector3.yAxis, 1) end
			if caught >= 1 then -- 巻かれた。最後に立っていた所へ
				caught = 0
				falls += 1
				Act:FireServer("web")
				Hud.veil(0, 0.12); Fx.sound("rustle", nil, 1, 0.7)
				task.delay(0.25, function()
					local x2, y2 = pt.webin[1], pt.webin[2]
					r.CFrame = back or CFrame.new(Props.at(x2, y2, Stage.h(y2)) + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.pi, 0)
					r.AssemblyLinearVelocity = Vector3.zero
					Hud.veil(1, 0.5)
				end)
				Hud.say(falls == 1 and { "糸に巻かれた。……もがくほど、絡む。", "落ち葉が貼り付いているのは、渦を巻く糸だけだ。" } or { "真ん中から、まっすぐ伸びる糸。あれには、葉が一枚も付いていない。" })
			end
		end
	end
	-- 道の矢印：切れていない縦糸で、真ん中へ。そこから、向こう岸へ
	function Q.goal(x: number, y: number): { number }?
		if get("Step") ~= "web" then return nil end
		local d = math.sqrt((x - WC[1]) ^ 2 + (y - WC[2]) ^ 2)
		if y > -88 then return pt.webout end
		if d < 2.4 or y > WC[2] + 0.4 and firm(x, y) then
			local e = x > 2 and spokes[7] or x < -2 and spokes[10] or spokes[7]
			return { e[1], e[2] + 1.2 }
		end
		if firm(x, y) and inside(x, y) then return { WC[1], WC[2] } end
		local a, b = spokes[1], spokes[4]
		local s = (a[1] - x) ^ 2 + (a[2] - y) ^ 2 < (b[1] - x) ^ 2 + (b[2] - y) ^ 2 and a or b
		return (s[1] - x) ^ 2 + (s[2] - y) ^ 2 < 2 and { WC[1], WC[2] } or { s[1], s[2] }
	end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		field = { "枯れた桑畑。木に一枚ずつ、札が下がっている。" },
		web = { "霧が切れた。……橋が、ない。", "谷を、大きな巣が、渡っている。" },
		house = { "渡りきった。茅葺きの、大きな家がある。", "誰もいないはずの家から、機の音がする。" },
		kura = { "繭の蔵だ。棚の蚕は、どれも、糸を吐いたまま、乾いている。" },
		dig = {},
		stair = { "蜘蛛の腹から出てきたのは、織物の切れ端ばかりだった。", "奥に、戸がある。" },
		loom = { "機の音が、やんだ。", "機が、三つ。壁に、杼を掛ける釘が、三つ。" },
		doll = { "天井の梁で、何かが、かくりと動いた。" },
		wish = { "人形の手には、針だこがあった。織り手の、手だ。", "窓の下の机に、紙が一枚。" },
		last = { "梁の上から、糸を引く音がする。", "……お絹。その名を、持っていこう。" },
		boss = { "@okinu1" },
	}
	function Q.step(s: string)
		if STEP[s] and #STEP[s] > 0 then Hud.say(STEP[s]) end
		if s == "name" then
			Hud.look(nil)
			After.memory(function() Hud.say({ "一度は、妹を差し出した。夜が明ける前に、自分の名を、重ねた。", "帳面を開き、名を、寄せてみよう。" }) end)
		elseif s == "boss" then Fx.wail(0.55, true); st.raged, st.shades = false, 0; task.delay(5.6, function() if get("Step") == "boss" then Hud.title("絡新婦", "", 2.4) end end)
		elseif s == "purge" then Hud.tip("膝をついた絡新婦に近づき、最後の一太刀で祓う（斬る）"); task.delay(1.2, function() if get("Step") == "purge" then Hud.say({ "@okinu3" }) end end) end
	end
	function Q.warp(c: any)
		if c == "attic" then Fx.sound("creak", nil, 1, 0.7); Hud.say({ "屋根裏は、一面の、白い糸。", "吊るされた人形が、みな、こちらを向いた。" }) end
	end
	function Q.event(k: string, a: any, b: any, c: any)
		if k == "woven" then
			local p = Props.at(pt.peg3[1], pt.peg3[2], pt.peg3[3])
			Fx.sound("kin", p, 0.7, a and 1 or 0.6)
			if a then
				Hud.say({ "鶴の杼が、釘に収まった。", "……機が、ひとりでに、動き出す。" })
				for i = 0, 8 do task.delay(0.8 + i * 0.52, function() Fx.sound("creak", Props.at(pt.loom3[1], pt.loom3[2], 1), 0.6, 1.25 + (i % 2) * 0.2); Fx.motes("ash", Props.at(pt.crane[1], pt.crane[2], 1.6), Vector3.yAxis, 1) end) end
				task.delay(5.4, function() Fx.hit(0.4); Fx.sound("bell", nil, 0.5, 1.2); Hud.say({ "織り上がったのは、鶴。途切れていた、三つ目の柄だ。", "この家の織り手は、三人いた。" }) end)
			else
				Fx.hit(0.6)
				Hud.say(c >= 2 and { "柄が違う。……人形が、直しに来る。", "反物は、麻の葉、鱗、鶴の順。釘に残っているのは、麻の葉と、鱗。" } or { "釘が、杼を、振り落とした。", "……梁から、何か下りてくる。" })
			end
		elseif k == "wish" then
			if a then Hud.say({ "下の「いと」は、薄く、ふるえている。", "上の「きぬ」は、力いっぱい、書いてある。" })
			else Hud.say({ "……違う。濃い墨は、薄い墨の、上にある。" }) end
		elseif k == "kage" then
			st.shades = (st.shades or 0) + 1
			Fx.wail(0.35, true)
			Hud.tip(st.shades == 1 and "影は、天井から糸で吊られている。糸の無い、本物を斬れ" or "糸の無い、本物を斬れ")
			task.delay(6, function() Hud.tip("") end)
		elseif k == "real" then
			Fx.hit(1.2); Hud.flash(Color3.fromRGB(236, 236, 230), 0.45); Fx.sound("break", nil, 0.9)
			Hud.tip("本物だ。いまだ、斬り込め"); task.delay(4, function() Hud.tip("") end)
		elseif k == "thread" then
			Fx.sound("rustle", a, 1, 1.3); Fx.web(a + Vector3.new(0, 0.2, 0), 5.5, Color3.fromRGB(226, 228, 222), 0.9); Fx.motes("ash", a + Vector3.new(0, 4, 0), Vector3.yAxis, 4)
		elseif k == "limp" then
			st.limp = (st.limp or 0) + 1
			if st.limp <= 3 then Hud.tip("糸が残っている。倒れた人形を、もう一度斬る"); task.delay(4, function() Hud.tip("") end) end
		end
	end
	function Q.open()
		task.delay(4.5, function() if get("Step") == "start" and phase() == "path" then Hud.say({ "西の谷。国じゅうの絹を織った家が、一軒だけ、あったという。", "里の繕い手、糸乃は言った。", "@itono1", "……渡された布の端は、鋏で、切り取られていた。" }) end end)
	end
	function Q.win()
		Hud.say({ "@nanashi12", "@okinu6", "@nanashi13" })
		task.wait(14)
	end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		if phase() == "path" and not X.foe() then
			local s = get("Step")
			if s == "field" then for _, k in { "soba", "haha", "kinu" } do if not has(k) then on[k] = "桑の札" end end
			elseif s == "house" then on.door = "戸口"
			elseif s == "stair" then if has("hi2") then on.kuraOut = "奥の戸" else on.hi2 = "籠" end
			elseif s == "loom" and (get("Crane") or 0) == 0 then
				if not has("cloth") then on.cloth = "反物" else
					if not has("hi1") then on.hi1 = "杼" end
					if not has("hi3") then on.hi3 = "杼" end
					on.peg = "空いた釘"
				end
			elseif s == "wish" then if get("Lamp") then on.desk = "願い書" else on.andon = "行灯" end
			elseif s == "last" then on.ladder = "はしご" end
		end
		for k, f in flags do f.set(on[k]) end
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("蚕の谷", "桑畑を、奥へ進む")
		elseif s == "field" then
			local n = 0
			for _, k in { "soba", "haha", "kinu" } do if has(k) then n += 1 end end
			Hud.guide("桑の木の札　" .. n .. " / 3", n >= 3 and "霧の奥で、何かが、はためいている" or "木に下がった札を調べる")
		elseif s == "web" then Hud.guide("渡れる糸", late > 60 and "真ん中から、まっすぐ伸びる糸の上だけを歩く" or late > 25 and "落ち葉の付いた糸と、付いていない糸がある" or "巣を渡り、向こう岸の家へ")
		elseif s == "house" then Hud.guide("糸の家", "戸口から、中へ入る")
		elseif s == "kura" then Hud.guide("繭の蔵", "棚の間を、奥へ進む")
		elseif s == "stair" then Hud.guide("繭の蔵", has("hi2") and "奥の戸から、機織りの間へ" or "東の棚の下の、籠を調べる")
		elseif s == "loom" and get("Wave") == 0 and (get("Crane") or 0) == 0 then
			Hud.guide("途切れた反物", not has("cloth") and "壁の、長い反物を調べる" or late > 110 and "反物の最後は、麻の葉、鱗。次に来る柄は、鶴" or late > 50 and "柄は、三つの繰り返し。最後に、足りない物を選ぶ" or "空いた釘に、正しい杼を掛ける")
		elseif s == "wish" then Hud.guide("二枚重ねの名", not get("Lamp") and "行灯に、火を入れる" or late > 70 and "上から書いた濃い名が、後の名" or "願い書を灯りに透かし、書かれた順を確かめる")
		elseif s == "name" then Hud.guide("名寄せ", late > 150 and "機を織る家の姉、お絹。差し出したのは、自分自身。妹に許されること" or late > 70 and "最後に書かれた名は、自分の名。一度は、妹の名を書いた" or "帳面を開き、三つの欄を埋める")
		elseif s == "last" then Hud.guide("屋根裏", "はしごを上る")
		else Hud.guide(nil) end
	end
	local wind = Fx.sound("wind_low", nil, 0.12, 0.8, true)
	function Q.tick(r: BasePart, dt: number)
		place()
		if get("Step") == "web" or get("Step") == "house" then net(r, dt) else st.sticky = nil end
		local lit = get("Lamp") and 1.5 + 0.25 * math.noise(os.clock() * 4, 7) or 0
		flame.Brightness += (lit - flame.Brightness) * math.min(1, dt * 2)
		wind.Volume = r.Position.Z < 0 and 0.16 or 0.05
		for _, m in X.Mobs.list do
			if m.kind == "jorogumo" and m.alive and not st.raged and m.hp > 0 and m.hp < m.o:GetAttribute("Max") * 0.5 then st.raged = true; Hud.say({ "@okinu2" }) end
		end
	end
	function Q.reset() st.raged, st.shades, st.limp, st.sticky = false, 0, 0, nil; seen, caught, falls = false, 0, 0 end
	Props.lights(); Props.lamps(); place()
	return Q
end
