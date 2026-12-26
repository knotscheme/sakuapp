--!strict
-- 二章「異議なし」鐘なし山。調べる物・語り・動く鐘と池・道しるべ
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Props, Memory = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Memory"))
local M = C.M
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.50, tint = Color3.new(0.95, 0.98, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end

	-------------------------------------------------- 一本だたらの跡
	local TRACE = {
		{ "金床を調べる", pt.anvil, { "寺の境内に、鉄の金床。鎚の跡が、どれも深い。", "まわりに、片足だけの、大きな跡が残っている。" } },
		{ "岩のくぼみを調べる", pt.rock, { "岩が、足の形にくぼんでいる。右の足ばかりが、三つ。", "高い所から、跳んで下りたのだ。" } },
		{ "丸太を調べる", pt.logs, { "割りかけの丸太。切り口は、鎚でつぶされている。", "まだ、温かい。……すぐ近くにいる。" } },
	}
	for i, q in TRACE do
		add(q[1], "調べる", q[2], function() Hud.say(q[3]); if i > 1 then Fx.sound("stomp", nil, 0.25, 0.7) end; look("trace" .. i) end, step("yard"))
		flag("trace" .. i, q[2], 1.6)
	end
	add("地蔵に手を合わせる", "拝む", pt.jizo, function() look("jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "石段の途中に、地蔵が一つ。首に、新しい布が巻いてある。" }) end)

	-------------------------------------------------- 本堂：連署状と日記
	add("連署状を読む", "読む", pt.form, function()
		if get("Step") == "brush" then
			Hud.menu("この十二の名は", "日記の字と、見比べる", {
				{ "十二人が、順に書いた", function() look("brush1") end },
				{ "一人が、十二人分を書いた", function() look("brush2") end },
				{ "書いた後で、塗り替えられた", function() look("brush3") end },
			})
			return
		end
		look("form")
		Hud.paper("鐘を　下ろすこと\n僧十二人　異議なし", "里の寄合へ送った、寺の書き付け。\n十二の名が、きれいに並んでいる。\nどの名も、最後の「はね」が、右へ長く流れている。")
	end, function() return get("Step") ~= "start" and get("Step") ~= "yard" and get("Step") ~= "forge" end)
	add("僧たちの日記を読む", "読む", pt.diary, function()
		look("diary")
		Hud.paper("今日も　鐘を撞いた\n里の者が　泣いて帰った", "鐘の音は、忘れた名を、思い出させるという。\n十二冊の日記。字の癖は、十二通り。\n「はね」を長く流す者は、一人もいない。")
	end)
	add("住職の日記を読む", "読む", pt.diary2, function()
		look("diary2")
		Hud.paper("皆　納得したことに\nわしが　書くしかない", "住職の日記。\nどの字も、「はね」が、右へ長く流れている。")
	end)
	flag("form", pt.form, 1.5); flag("diary", pt.diary, 1.5); flag("diary2", pt.diary2, 1.5)
	Props.glint(pt.form[1], pt.form[2], Stage.h(pt.form[2]) + 1.62) -- 紙は、机の上の物がそのまま照らされる

	-------------------------------------------------- 十三枚目の座布団
	for _, y in { -46.4, -41.6 } do
		add("座布団を調べる", "調べる", { -25.4, y }, function() Hud.say({ "仏の方を向いて、前の縁が、すり減っている。", "……ほかの座布団も、みな同じだ。" }) end, step("seat", "crows", "bell"))
	end
	add("はずれた座布団を調べる", "調べる", pt.seat, function()
		if get("Step") ~= "seat" then Hud.say({ "この一枚だけ、後ろの縁が、すり減っている。", "十二人の寺に、座布団が、十三枚。" }) return end
		if not has("bell") then Hud.say({ "この一枚だけ、仏に背を向けて、すり減っている。", "……先に、鐘の内側を見ておこう。" }) return end
		Hud.menu("この座布団に、座るか", "仏に背を向け、皆の顔を見て座っていた者がいる", { { "座る", function() look("seat") end }, { "まだ、座らない", function() end } })
	end, function() return get("Step") ~= "start" and get("Step") ~= "yard" and get("Step") ~= "forge" end)
	flag("seat", pt.seat, 1.3)

	-------------------------------------------------- 鐘と池
	local pond = Props.water(CFrame.new(Props.at(pt.pond[1], pt.pond[2], 15.0)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.12, pt.pond[3] * 2, pt.pond[3] * 2) * M, true)
	local bell = Props.make({ "BellBronze" })
	local sunk, hung = Props.cf(17.5, -41.6, 13.05, 20, 58), Props.cf(pt.bell[1], pt.bell[2], pt.bell[3], 0, 0)
	local lip, below = Props.cf(12.6, -46.2, 15.55, 20, 70), Props.cf(pt.bell[1], pt.bell[2], 15.7, 0, 30)
	local swing = 0 -- 鳴った後の揺れ
	local function place()
		local s = get("Bell") or 0
		local cf = hung
		if s == 0 then cf = sunk
		elseif s == 1 then
			local t = math.clamp(now() - (get("BellAt") or 0), 0, 8.5)
			local e = function(a: number, b: number): number local u = math.clamp((t - a) / (b - a), 0, 1); return u * u * (3 - 2 * u) end
			cf = t < 3 and sunk:Lerp(lip, e(0, 3)) or t < 5.6 and lip:Lerp(below, e(3, 5.6)) or below:Lerp(hung, e(5.6, 8.3))
		end
		if swing > 0.01 then cf = CFrame.new(cf.Position + Vector3.new(0, 1.74 * M, 0)) * CFrame.Angles(0, 0, math.sin(os.clock() * 2.6) * 0.09 * swing) * CFrame.new(0, -1.74 * M, 0) * cf.Rotation end
		bell.set(cf)
	end
	add("水門を開ける", "開ける", pt.sluice, function() look("sluice"); Fx.sound("drag", nil, 0.8, 0.8) end, function() return get("Step") == "bell" and not get("Pond") end)
	add("巻き上げ機を回す", "回す", pt.winch, function() look("winch"); Fx.sound("drag", nil, 0.6, 1.1) end, function() return get("Step") == "bell" and get("Bell") == 0 end)
	add("溝を調べる", "調べる", pt.rut, function()
		st.rut = true
		Hud.say({ "重い物を、引きずった溝だ。", "池へ向かう溝は深く、戻る溝は、浅い。", "……行きは重く、帰りは軽かった。" })
	end, step("bell"))
	add("空の鐘楼を調べる", "調べる", pt.bell, function() Hud.say({ "鐘を吊るす縄が、切られずに、ほどいてある。", "盗まれたのではない。誰かが、下ろしたのだ。" }) end, function() return get("Step") == "bell" and get("Bell") == 0 end)
	add("鐘の内側をのぞく", "のぞく", pt.bell, function()
		look("bell")
		Hud.paper("円慶\nここに　異を唱う", "鐘の内側の、下からしか見えない所。\nのみで、深く彫ってある。\n名簿の十二人の中に、円慶という名は、ない。")
	end, step("seat", "name", "last"))
	flag("rut", pt.rut, 1.0); flag("winch", pt.winch, 1.6); flag("sluice", pt.sluice, 1.6); flag("bell", pt.bell, 1.7)
	State:GetAttributeChangedSignal("Pond"):Connect(function()
		if get("Pond") then Fx.sound("drag", Props.at(13, -34.2, 15.6), 1, 0.6); Hud.say({ "水が、山の下へ落ちていく。", "……底に、青い物が見える。鐘だ。" }) end
	end)
	State:GetAttributeChangedSignal("Bell"):Connect(function()
		local s = get("Bell")
		if s == 1 then
			Hud.say({ "縄が張り、鐘が、泥の中から起き上がる。" })
			for i = 0, 5 do task.delay(i * 1.35, function() Fx.sound("drag", bell.now.Position, 1, 0.62 + i * 0.03); Fx.hit(0.35) end) end
			task.delay(2.8, function() Fx.dust(lip.Position, 1.4) end)
		end
	end)

	-------------------------------------------------- 板木
	for i, k in { "bangi1", "bangi2" } do
		add("板木を打つ", "打つ", pt[k], function() look(k) end, step("boss"))
		flag(k, pt[k], 2.5)
	end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		yard = { "石段の上に出た。修行場だ。", "地面が、丸くへこんでいる。……足跡にしては、大きすぎる。" },
		hall = { "鎚の音が、止んだ。", "奥に、本堂が見える。西の戸が、開いている。" },
		brush = { "十二の名と、十二冊の日記。", "……字を、見比べてみよう。連署状の前で。" },
		chant = { "十二の名は、住職が一人で書いた物だった。", "「異議なし」は、作られた言葉だ。", "……外で、木魚が鳴っている。叩く者は、いないのに。" },
		bell = { "経が、止んだ。", "東の鐘楼に、鐘がない。" },
		crows = { "鐘の音に、杉の梢が、いっせいに騒いだ。" },
		seat = { "鴉の羽が、降っている。", "鐘の内側に、何か、彫ってある。" },
		last = { "岩座へ続く石段が、開いた。", "……円慶。その名を、持っていこう。" },
		boss = { "@enkei1" },
	}
	function Q.step(s: string)
		if STEP[s] then Hud.say(STEP[s]) end
		if s == "chant" then for i = 0, 7 do task.delay(6 + i * 0.6, function() if get("Step") == "chant" then Fx.sound("mokugyo", Props.at(0, -44, 16), 0.8, 0.95) end end) end end
		if s == "boss" then Fx.wail(0.55, true); st.sky, st.raged = 0, false; task.delay(3.4, function() if get("Step") == "boss" then Hud.title("大天狗", "", 2.4) end end) end
		if s == "purge" then Hud.tip("膝をついた大天狗に近づき、最後の一太刀で祓う（斬る）"); task.delay(1.2, function() if get("Step") == "purge" then Hud.say({ "@enkei3" }) end end) end
	end
	function Q.warp(_) end
	function Q.event(k: string, a: any, b: any)
		if k == "brush" and a == false then
			Hud.say({ "……違う。", "「はね」の流れを、日記と見比べよう。" })
		elseif k == "winch" then
			if a then Hud.say({ "もう少し。水が引くのを、待とう。" }) else Hud.say({ "縄が張ったまま、動かない。", "水が、鐘を抱えている。……先に、池の水を抜かなければ。" }) end
		elseif k == "memory" then
			Hud.look(nil)
			Memory.show({ { "enkei", 0.6, 11.0, 0.42 }, { "ryonen", 12.8, 13.0, 0.58 } }, 27)
			Hud.say({ "@enkei4", "@enkei5", "@ryonen1", "@ryonen2" }, function()
				Hud.say({ "声が、消えた。", "懐の帳面が、重くなった気がする。……名を、寄せてみよう。" })
			end)
		elseif k == "bangi" then
			Fx.sound("mokugyo", Props.at(pt[a][1], pt[a][2], 22), 1, 0.55); Fx.hit(0.3)
		elseif k == "toll" then
			swing = 1
			local p = Props.at(pt.bell[1], pt.bell[2], 17)
			Fx.sound("bell", nil, a == "none" and 0.6 or 1, 0.62); Fx.sound("kin", nil, 0.4, 0.5)
			if a == "first" then
				Fx.hit(0.9); Fx.ring(p, 22 * M, 1.4); Fx.leaves(p, Vector3.zAxis, 30)
				Hud.say({ "鐘が、鳴った。", "忘れていた誰かの名が、喉まで、出かかった。" })
			elseif a == "fall" then
				Fx.hit(1.2); Hud.flash(Color3.fromRGB(240, 238, 228), 0.6)
				Hud.tip("鐘が、答えた。いまだ、斬り込め"); task.delay(4.5, function() Hud.tip("") end)
			elseif a == "none" then Hud.tip("地にいる天狗には、効かない。宙へ昇ったら、打つ"); task.delay(3.5, function() Hud.tip("") end)
			elseif a == "crack" then Fx.sound("break", nil, 0.8, 0.6); Hud.tip("鐘が割れた。天狗は、もう飛ばない"); task.delay(4, function() Hud.tip("") end) end
		end
	end
	function Q.open()
		task.delay(4.5, function() if get("Step") == "start" and phase() == "path" then Hud.say({ "灯ノ里の北。鐘の音で、刻を知らせていた山。", "その鐘が鳴らなくなって、僧が十二人、下りてこない。", "@tomori4", "……誰に、聞いたのだろう。" }) end end)
	end
	function Q.win()
		Hud.say({ "@nanashi3", "@enkei6", "@nanashi4" })
		task.wait(14.6)
	end
	-------------------------------------------------- 道しるべ
	local function mark(on: { [string]: string }) for k, f in flags do f.set(on[k]) end end
	function Q.frame()
		if phase() ~= "path" then mark({}) return end
		local s, late, on = get("Step"), os.clock() - (st.stepAt or 0), {} :: { [string]: string }
		if s == "boss" then
			for _, m in X.Mobs.list do if m.up then on.bangi1, on.bangi2 = "板木", "板木" end end
		elseif not X.foe() then
			if s == "yard" then for i = 1, 3 do if not string.find(get("Traces") or "", tostring(i)) then on["trace" .. i] = "調べる" end end
			elseif s == "hall" then for _, k in { "form", "diary", "diary2" } do if not has(k) then on[k] = "読む" end end
			elseif s == "brush" then on.form = "連署状"
			elseif s == "bell" and get("Bell") == 0 then
				if not st.rut then on.rut = "溝" end
				if not get("Pond") and (st.rut or late > 40) then on.sluice = "水門" end
				if get("Pond") or late > 25 then on.winch = "巻き上げ機" end
			elseif s == "seat" then if not has("bell") then on.bell = "鐘" elseif late > 45 then on.seat = "座布団" end end
		end
		mark(on)
	end
	function Q.head(s: string)
		local late = os.clock() - (st.stepAt or 0)
		if s == "start" then Hud.guide("鐘なし山", "石段を、上る")
		elseif s == "yard" then Hud.guide("大きな足跡　" .. #(get("Traces") or "") .. " / 3", "修行場に残された跡を調べる")
		elseif s == "hall" then
			local n = (has("form") and 1 or 0) + (has("diary") and 1 or 0) + (has("diary2") and 1 or 0)
			Hud.guide("鐘なし山の本堂　" .. n .. " / 3", n == 0 and "西の本堂へ入り、残された書き物を読む" or "連署状と、二つの日記を読む")
		elseif s == "brush" then Hud.guide("十二人の筆", late > 50 and "「はね」が流れる字を書くのは、住職だけ" or "連署状の前で、誰が書いたかを考える")
		elseif s == "chant" then Hud.guide("木魚の音", "本堂の外へ出る")
		elseif s == "bell" then
			local b = get("Bell") or 0
			if b > 0 then Hud.guide("戻らない鐘", "鐘が、吊り上がるのを待つ")
			elseif not get("Pond") then Hud.guide("戻らない鐘", late > 60 and "鐘は池の底。水門を開けて、水を抜く" or st.rut and "溝は、池へ続いている" or "鐘楼のまわりを調べる")
			else Hud.guide("戻らない鐘", "巻き上げ機で、鐘を引き上げる") end
		elseif s == "seat" then Hud.guide("十三枚目", not has("bell") and "鐘楼の鐘の、内側を見る" or late > 60 and "本堂の、仏に背を向けた座布団に座る" or "十二人の寺に、座布団が十三枚。違う一枚に座る")
		elseif s == "name" then Hud.guide("名寄せ", late > 150 and "僧の円慶。同じ寺の住職。願いは、反対した者を残すこと" or late > 70 and "名は、鐘の内側に。名簿を書いたのは、住職" or "帳面を開き、三つの欄を埋める")
		elseif s == "last" then Hud.guide("岩座へ", "北の石段を、上りきる")
		else Hud.guide(nil) end
	end
	local depth = 15.0
	function Q.tick(r: BasePart, dt: number)
		swing *= math.exp(-dt * 0.22)
		place()
		local want = get("Pond") and 12.6 or 15.0
		depth += math.clamp(want - depth, -dt * 0.5, dt * 4)
		pond.CFrame = CFrame.new(Props.at(pt.pond[1], pt.pond[2], depth)) * CFrame.Angles(0, 0, math.pi / 2)
		-- 大天狗：昇った時の手掛かりと、半分まで斬られた時の声
		for _, m in X.Mobs.list do
			if m.kind == "tengu" and m.alive then
				if m.up and not st.skyOn then
					st.sky = (st.sky or 0) + 1
					Hud.tip(st.sky == 1 and "宙へ昇った。板木を打てば、鐘が答える" or "板木を打て"); task.delay(5, function() Hud.tip("") end)
				end
				st.skyOn = m.up
				if not st.raged and m.hp > 0 and m.hp < m.o:GetAttribute("Max") * 0.5 then st.raged = true; Hud.say({ "@enkei2" }) end
			end
		end
	end
	function Q.reset() st.rut, st.sky, st.raged, st.skyOn = false, 0, false, false end
	Props.lights(); Props.lamps(); place()
	return Q
end
