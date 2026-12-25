--!strict
-- 三章「二人分の膳」沈み沼。水位・水門の輪・子守唄の鈴・井戸の底
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Props, Memory = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Memory"))
local M = C.M
local SONG = { "yanagi", "hashi", "ido", "yashiro" }
local WORD = { yanagi = "柳", hashi = "橋", ido = "井戸", yashiro = "社", suisha = "水車" }
local VERSE = { "一つ　柳に日が暮れて", "二つ　橋から名を呼んで", "三つ　井戸の底で待っている", "四つ　社で手を合わす" }
local LEVEL = { high = -0.32, mid = -1.5, low = -2.86 }
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.55, tint = Color3.new(0.88, 0.98, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end

	-------------------------------------------------- 水と、動く物
	local sea = Props.water(CFrame.new(Props.at(0, -70, LEVEL.high)), Vector3.new(118, 0.04, 200) * M)
	local pool = Props.water(CFrame.new(Props.at(0, 110, -2.52)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.03, 33, 33) * M, true)
	pool.Transparency = 0.35
	local level = LEVEL.high
	local wheel = { Props.make({ "WheelPlank" }), Props.make({ "WheelPlank" }) }
	local hub = { Props.cf(pt.hub1[1], pt.hub1[2], pt.hub1[3], pt.hub1[4]), Props.cf(pt.hub2[1], pt.hub2[2], pt.hub2[3], pt.hub2[4]) }
	local spin = { 0, 0 }
	local crank = Props.make({ "CrankIron" })
	local boat = Props.make({ "BoatIta" })
	local web = Props.make({ "WellWeb" })
	web.set(Props.cf(pt.web[1], pt.web[2], pt.web[3]))
	local bells: { [string]: any } = {}
	for _, k in { "suzu_yanagi", "suzu_hashi", "suzu_ido", "suzu_yashiro", "suzu_suisha", "pit_yanagi", "pit_hashi", "pit_ido", "pit_yashiro" } do
		local o = Props.make({ "SuzuBronze", "SuzuShoji" })
		bells[k] = { o = o, cf = Props.cf(pt[k][1], pt[k][2], pt[k][3]) * CFrame.new(0, 0.29 * M, 0), swing = 0 }
	end
	local function shake(k: string)
		local b = bells[k]
		if not b then return end
		b.swing = 1
		b.t = os.clock()
	end
	local function place(dt: number)
		for k, b in bells do
			b.swing *= math.exp(-dt * 0.9)
			local wind = math.sin(os.clock() * 1.3 + b.cf.X) * 0.035
			b.o.set(b.cf * CFrame.Angles(wind + math.sin((os.clock() - (b.t or 0)) * 9) * 0.55 * b.swing, 0, wind * 0.6) * CFrame.new(0, -0.29 * M, 0))
		end
		local moving = now() - (get("WaterAt") or -99) < 6
		if moving and get("Water") == "mid" then spin[1] += dt * 2.1 elseif moving and get("Water") == "low" then spin[2] += dt * 2.1 end
		for i = 1, 2 do wheel[i].set(hub[i] * CFrame.Angles(0, 0, spin[i])) end
		local c = get("Crank") or 0
		crank.fade(c == 1 and 1 or 0)
		if c == 0 then crank.set(Props.cf(pt.crank[1], pt.crank[2], pt.crank[3], 40, 90))
		else crank.set(hub[get("Water") ~= "high" and get("Step") ~= "wade" and get("Step") ~= "boat" and now() - (get("WaterAt") or -99) > 7 and 2 or 1] * CFrame.Angles(0, 0, spin[1] + spin[2])) end
		boat.set(Props.cf(pt.moor[1], pt.moor[2], level + 0.02 + math.sin(os.clock() * 0.9) * 0.02, 74, 0) * CFrame.Angles(math.sin(os.clock() * 0.7) * 0.02, 0, math.sin(os.clock() * 0.8) * 0.03))
	end

	-------------------------------------------------- 調べる物
	add("地蔵に手を合わせる", "拝む", pt.jizo, function() look("jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "水の中に立つ地蔵。膝まで、苔が上っている。" }) end)
	add("水門の輪を回す", "回す", pt.wheel1, function()
		if (get("Crank") or 0) == 0 then Hud.say({ "輪の真ん中に、四角い穴がある。取っ手が、抜かれている。", "……誰も、水を抜けないように。" }) return end
		look("wheel1")
	end, function() return get("Water") == "high" end)
	add("小舟に乗る", "乗る", pt.boat, function() Fx.sound("splash", nil, 0.7, 0.7); look("boat") end, step("loft"))
	add("承諾書を読む", "読む", pt.form, function()
		look("form")
		Hud.paper("沼の鎮めに　一人\n十軒　承諾いたす", "庄屋の蔵に残された、村の承諾書。\n十の家の印が、並んでいる。\n一つだけ、家の名が、墨で塗られている。\nその印は、右下が欠けている。")
	end, step("inside", "wheel"))
	add("鉄の取っ手を取る", "取る", pt.crank, function() look("crank"); Fx.sound("sheathe", nil, 0.8, 0.7); Hud.say({ "ずしりと重い、鉄の取っ手。", "水門の輪に、合いそうだ。" }) end, function() return get("Step") == "inside" and get("Crank") == 0 end)
	add("窓から舟へ戻る", "戻る", pt.window, function()
		if not has("form") then Hud.say({ "机の上に、書き付けがある。", "……先に、読んでおこう。" }) return end
		if get("Crank") ~= 1 then Hud.say({ "棚の上に、鉄の取っ手がある。", "……あれが要る。" }) return end
		Fx.sound("splash", nil, 0.6, 0.8); look("window")
	end, step("inside"))
	add("金床を調べる", "調べる", pt.anvil, function()
		look("anvil")
		Hud.paper("六", "金床の角に、鍛冶の刻印。\n丸の中に、六の字。右下が、欠けている。\n里で受け取った刀の、茎にある物と同じ。\n……六郎太の、印だ。")
	end, function() return has("form") and get("Water") ~= "high" end)
	add("子どもの絵を見る", "見る", pt.forge, function()
		look("drawing")
		Hud.paper("さよ", "火の消えた炉のそばに、子どもの絵。\n柳、橋、井戸、社が、道の順に並ぶ。\n井戸のそばに、小さな子が立っている。\n\n一つ　柳に日が暮れて\n二つ　橋から名を呼んで\n三つ　（墨で塗られて、読めない）\n四つ　社で手を合わす")
	end, function() return has("form") and get("Water") ~= "high" end)
	add("二つ目の輪を回す", "回す", pt.wheel2, function() look("wheel2") end, step("low"))
	for _, k in { "yanagi", "hashi", "ido", "yashiro", "suisha" } do
		local name = "suzu_" .. k
		add(WORD[k] .. "の鈴を鳴らす", "鳴らす", pt[name], function()
			shake(name)
			look(name)
		end, function() return get("Step") == "bells" end)
		flag(name, pt[name], 1.9)
	end
	add("井戸の底へ下りる", "下りる", pt.well, function() look("well") end, step("last"))
	for _, k in SONG do
		local name = "pit_" .. k
		add(WORD[k] .. "の鈴を鳴らす", "鳴らす", pt[name], function() shake(name); look(name) end, step("boss"))
		flag(name, pt[name], 2.6)
	end
	flag("wheel1", pt.wheel1, 2.1); flag("boat", pt.boat, 1.4); flag("form", pt.form, 1.4); flag("crank", pt.crank, 1.5); flag("window", pt.window, 1.9)
	flag("anvil", pt.anvil, 1.5); flag("forge", pt.forge, 1.5); flag("wheel2", pt.wheel2, 2.1); flag("well", pt.well, 1.7)
	Props.sheet(pt.form[1], pt.form[2], 0.5)
	Props.sheet(pt.forge[1] - 0.5, pt.forge[2] - 0.7, Stage.h(pt.forge[2]) + 0.5)
	State:GetAttributeChangedSignal("Water"):Connect(function()
		local w = get("Water")
		if w == "high" then level = LEVEL.high return end
		Fx.sound("drag", nil, 0.8, 0.7); Fx.sound("water", nil, 0.9, 0.8); Fx.hit(0.5)
		Hud.say(w == "mid" and { "取っ手がはまった。重い輪が、軋んで回る。", "水が、低い方へ、引いていく。" } or { "もう一つの輪が回る。", "沼の底が、見えてくる。……井戸だ。" })
	end)

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		loft = { "水門だ。輪が一つ、岸に小舟が一つ。", "水の向こうに、蔵の二階だけが、顔を出している。" },
		inside = { "庄屋の蔵。濡れた藁の匂いがする。", "机の上に、紙が一枚。" },
		wheel = { "水門の輪に、取っ手をはめる。" },
		wade = { "水が引いた後に、小さな足跡が、点々と付いている。", "……今、付いた物だ。" },
		boat = { "足跡は、もう増えない。", "北に、舟小屋の屋根が見える。" },
		mud = { "蝦蟇の腹から、泥だらけの茶碗が、二つ出てきた。", "大きいのと、小さいの。" },
		smithy = { "泥の中の声が、やんだ。「田を、返せ」と、言っていた。", "西に、鍛冶場の跡がある。" },
		low = { "六郎太の印。ここは、六郎太の家だった。", "本人は、一人者だと言っていた。……膳を、二つ並べて。" },
		bells = { "井戸の口に、白い糸が張りつめている。刃が、通らない。", "風もないのに、五つの鈴が、小さく鳴っている。" },
		last = { "糸が、ほどけた。", "……小夜。その名を、持っていこう。" },
		boss = { "@sayo1" },
	}
	function Q.step(s: string)
		if STEP[s] then Hud.say(STEP[s]) end
		if s == "name" then
			Hud.look(nil)
			Fx.sound("rustle", nil, 0.8, 0.7)
			Memory.show({ { "otaki", 0.6, 12.2, 0.44 }, { "sayo", 14.0, 4.6, 0.57 } }, 19.6)
			Hud.say({ "@otaki1", "@otaki2", "@sayo5" }, function() Hud.say({ "三つ目の節は、消されたのだ。……思い出さないように。", "帳面を開き、名を、寄せてみよう。" }) end)
		elseif s == "boss" then Fx.wail(0.55, true); st.raged, st.walls = false, 0; task.delay(4.2, function() if get("Step") == "boss" then Hud.title("牛鬼", "", 2.4) end end)
		elseif s == "purge" then Hud.tip("膝をついた牛鬼に近づき、最後の一太刀で祓う（斬る）"); task.delay(1.2, function() if get("Step") == "purge" then Hud.say({ "@sayo3" }) end end) end
	end
	function Q.warp(c: any)
		if c == "down" then Fx.sound("splash", nil, 1, 0.6); Hud.say({ "縄を伝って、底へ下りた。", "割れた膳が、いくつも沈んでいる。どれも、二人分だ。" }) end
	end
	function Q.event(k: string, a: any, b: any, c: any)
		if k == "suzu" then
			local p = Props.at(pt["suzu_" .. a][1], pt["suzu_" .. a][2], pt["suzu_" .. a][3])
			shake("suzu_" .. a)
			local i = table.find(SONG, a) or 5
			Fx.sound("suzu", p, 1.2, b and ({ 1, 1.122, 1.335, 1.498, 0.8 })[i] or 0.72)
			if b then
				Hud.say({ VERSE[c] })
				if c >= 4 then
					task.delay(1.6, function()
						for i2, n in SONG do task.delay(i2 * 0.32, function() shake("suzu_" .. n); Fx.sound("suzu", nil, 0.8, ({ 1, 1.122, 1.335, 1.498 })[i2]) end) end
						task.wait(1.8)
						Fx.hit(0.5); Fx.sound("break", web.now.Position, 0.5, 1.4)
					end)
				end
			else
				Hud.say(a == "suisha" and { "水車の鈴だけ、音が濁っている。", "……子どもの絵に、水車はなかった。" } or c >= 3 and { "鈴が、みな黙った。最初から、やり直しだ。", "子守唄の順。三つ目は、絵の中で、橋と社の間にある物。" } or { "鈴が、みな黙った。", "……子守唄の、順だ。" })
			end
		elseif k == "pit" then
			shake("pit_" .. a)
			Fx.sound("suzu", nil, 1, b and ({ yanagi = 1, hashi = 1.122, ido = 1.335, yashiro = 1.498 } :: any)[a] or 0.72)
			if b then
				Fx.hit(1.2); Hud.flash(Color3.fromRGB(214, 232, 232), 0.5)
				Hud.tip("脚が止まり、壁から落ちた。いまだ、斬り込め"); task.delay(4.5, function() Hud.tip("") end)
			elseif c then Hud.tip("歌と違う鈴だ。耳を澄まし、歌に出る場所の鈴を鳴らす"); task.delay(4, function() st.song = nil end) end
		end
	end
	function Q.open()
		sea.CFrame = CFrame.new(Props.at(0, -70, LEVEL.high))
		task.delay(4.5, function() if get("Step") == "start" and phase() == "path" then Hud.say({ "東の低い土地。三年前の大水で、村が一つ、沈んだという。", "住んでいた者の名を、里の誰も、覚えていない。", "@rokurota1", "……二人分の膳の前で、六郎太は、そう言った。" }) end end)
	end
	function Q.win()
		Hud.say({ "@nanashi5", "@sayo4", "@nanashi6" })
		task.wait(13.6)
		if phase() == "win" then Hud.say({ "折れた角の先が、水の底で光っている。", "右下が、欠けている。……六郎太の、印と同じ所が。" }); task.wait(7.5) end
	end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		if phase() == "path" then
			local s, late = get("Step"), os.clock() - (st.stepAt or 0)
			if s == "boss" then
				for _, m in X.Mobs.list do if m.up then for _, k in SONG do on["pit_" .. k] = WORD[k] end end end
			elseif not X.foe() then
				if s == "loft" then on.boat = "小舟"; on.wheel1 = "水門の輪"
				elseif s == "inside" then
					if not has("form") then on.form = "読む" elseif get("Crank") == 0 then on.crank = "取っ手" else on.window = "窓" end
				elseif s == "wheel" then on.wheel1 = "水門の輪"
				elseif s == "smithy" then if not has("anvil") then on.anvil = "金床" end; if not has("drawing") then on.forge = "絵" end
				elseif s == "low" then on.wheel2 = "水門の輪"
				elseif s == "bells" then
					local n = get("Rung") == "" and 0 or #string.split(get("Rung"), ",")
					for _, k in { "yanagi", "hashi", "ido", "yashiro", "suisha" } do on["suzu_" .. k] = WORD[k] end
					if late > 120 and SONG[n + 1] then on = { ["suzu_" .. SONG[n + 1]] = WORD[SONG[n + 1]] } end
				elseif s == "last" then on.well = "井戸" end
			end
		end
		for k, f in flags do f.set(on[k]) end
	end
	function Q.head(s: string)
		local late = os.clock() - (st.stepAt or 0)
		if s == "start" then Hud.guide("沈み沼", "板の道を、奥へ進む")
		elseif s == "loft" then Hud.guide("沈んだ村", late > 40 and "東の桟橋の小舟で、蔵の二階へ渡る" or "水門と、桟橋を調べる")
		elseif s == "inside" then Hud.guide("庄屋の蔵", not has("form") and "机の上の書き付けを読む" or get("Crank") == 0 and "棚の上の、鉄の取っ手を取る" or "窓から、舟へ戻る")
		elseif s == "wheel" then Hud.guide("三つの水位", now() - (get("WaterAt") or -99) < 7 and "水が引くのを待つ" or "西の水門の輪に、取っ手をはめて回す")
		elseif s == "wade" then Hud.guide("小さな足跡", "水門のまわりに、何かいる")
		elseif s == "boat" then Hud.guide("舟小屋", "北へ、泥の道を進む")
		elseif s == "mud" then Hud.guide("田の跡", "橋を渡り、さらに北へ")
		elseif s == "smithy" then
			local n = (has("anvil") and 1 or 0) + (has("drawing") and 1 or 0)
			Hud.guide("鍛冶場の跡　" .. n .. " / 2", "西の鍛冶場で、残された物を調べる")
		elseif s == "low" then Hud.guide("三つの水位", get("Water") == "low" and "水が引くのを待つ" or "東の水門の輪を回し、井戸まで水を下げる")
		elseif s == "bells" then
			local n = get("Rung") == "" and 0 or #string.split(get("Rung"), ",")
			Hud.guide("子守唄の鈴　" .. n .. " / 4", late > 90 and n == 2 and "三つ目は、橋と社の間に描かれた物。井戸の鈴" or n == 2 and "三つ目の節は、読めない。子どもの絵を思い出す" or "子守唄の順に、鈴を鳴らす")
		elseif s == "name" then Hud.guide("名寄せ", late > 150 and "六郎太の娘、小夜。父の六郎太。もう一度、名を呼ばれること" or late > 70 and "欠けた印は、六郎太の物。絵の隅に「さよ」とある" or "帳面を開き、三つの欄を埋める")
		elseif s == "last" then Hud.guide("井戸", "糸のほどけた井戸から、底へ下りる")
		else Hud.guide(nil) end
	end
	local open = 0
	local wet = Fx.sound("water", nil, 0.12, 0.7, true)
	function Q.tick(r: BasePart, dt: number)
		local want = (LEVEL :: any)[get("Water")] or LEVEL.high
		level += math.clamp(want - level, -dt * 0.24, dt * 3)
		sea.CFrame = CFrame.new(Props.at(0, -70, level + math.sin(os.clock() * 0.5) * 0.008))
		wet.Volume = 0.10 + (now() - (get("WaterAt") or -99) < 6 and 0.4 or 0)
		local s = get("Step")
		local free = s == "name" or s == "last" or s == "down" or s == "boss" or s == "purge"
		open = math.clamp(open + (free and dt * 0.6 or -dt * 3), 0, 1)
		web.fade(open)
		place(dt)
		for _, m in X.Mobs.list do
			if m.kind == "ushioni" and m.alive then
				local v = get("Verse")
				if m.up and (not st.onWall or st.song ~= v) then
					if not st.onWall then st.walls = (st.walls or 0) + 1 end
					st.song = v
					Hud.tip("「" .. VERSE[v] .. "」" .. (st.walls == 1 and "　（歌に出る場所の鈴を鳴らす）" or ""))
					Fx.sound("suzu", m.spot, 0.9, ({ 1, 1.122, 1.335, 1.498 })[v])
				elseif not m.up and st.onWall then st.song = nil; Hud.tip("") end
				st.onWall = m.up
				if not st.raged and m.hp > 0 and m.hp < m.o:GetAttribute("Max") * 0.5 then st.raged = true; Hud.say({ "@sayo2" }) end
			end
		end
	end
	function Q.reset() st.raged, st.walls, st.onWall, st.song = false, 0, false, nil; level = LEVEL.high; spin[1], spin[2] = 0, 0 end
	Props.lights(); Props.lamps(); place(0)
	local _ = pool
	return Q
end
