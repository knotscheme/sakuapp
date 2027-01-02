--!strict
-- 六章「裏ノ里」。半鐘で裏返る里・六人の膳・違いのある座敷・手の廊下・底の穴。画面の端に、誰のものでもない手が、灯りを持っている
local HAYA = 2 -- 上の帯の助言を、早めに詳しくする（助け舟の「考え方」が出る60秒までに、答えに近い言葉へ）
local RS, Lighting, Tween = game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Set = require(Shared.Config), require(Shared.Stage), require(Shared.Set) :: any
local Props = require(script.Parent:WaitForChild("Props"))
local M = C.M
local rgb = Color3.fromRGB
local WARM, PALE = rgb(255, 176, 104), rgb(120, 190, 220)
return function(X: any): any
	local Act, Hud, Fx, State, st, phase, now = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase, X.now
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local has = function(id: string): boolean return table.find(string.split(get("Clues") or "", ","), id) ~= nil end
	local step = function(...): () -> boolean local l = { ... }; return function() return table.find(l, get("Step")) ~= nil end end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.34, tint = Color3.new(1, 0.98, 0.94) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: any) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local flags = {}
	local function flag(key: string, p: { number }, z: number) flags[key] = Hud.flag(Props.at(p[1], p[2], Stage.h(p[2]) + z), "") end

	-------------------------------------------------- 舞台に置いてある物を、名と場所で借りる
	local map = X.map
	local function grab(names: { string }, y0: number?, y1: number?): { any }
		local l = {}
		for _, n in names do
			for _, k in Stage.data.set[n] or { n } do
				for _, o in map:GetChildren() do
					if o.Name == k and o:IsA("BasePart") then
						local y = o.Position.Z / M
						if (not y0 or y > y0) and (not y1 or y < y1) then table.insert(l, o) end
					end
				end
			end
		end
		return l
	end
	local function veil(l: { any }, v: number) for _, o in l do if o.Transparency ~= v then o.Transparency = v end end end
	local ura = grab({ "Tare6", "Ie6" })
	local feast = grab({ "Taku6", "Zabu6", "Zen6", "Wan6" }, -124, -118)
	local mouth = grab({ "Kuchi6" })
	local twin: { [string]: { any } } = {}
	for _, k in { "AnOL", "AnOR", "AnXL", "AnXR", "ZaOL", "ZaOR", "WaOL", "WaOR", "JiOL", "JiOR" } do twin[k] = grab({ k }) end
	-- 里の灯り。半鐘が鳴ると、みな消える
	local town, lamps = {}, {}
	for _, o in map:GetChildren() do
		if o:IsA("BasePart") and o.Material == Enum.Material.Neon and o.Position.Z < -170 * M then
			table.insert(town, { o, o.Color })
			local near = false
			for _, q in lamps do if (q[2] - o.Position).Magnitude < 7.5 * M then near = true break end end
			if not near and #lamps < 12 then
				local g = Instance.new("PointLight")
				g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = rgb(255, 162, 84), 24, 1.5, false, Fx.spot(o.Position)
				table.insert(lamps, { g, o.Position })
			end
		end
	end
	-- 家の中と、穴の灯り。{ 光, 元の強さ, 組, x }
	local fire = {}
	for _, l in Stage.data.light do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = WARM, math.min(60, l[4] * 1.4), l[5], false, Fx.spot(Props.at(l[1], l[2], l[3]))
		table.insert(fire, { g, l[5], l[2] < -100 and "zen" or l[2] < -50 and "room" or l[2] < 12 and "rouka" or l[2] < 60 and "nushi" or "ana", l[1] })
	end
	local rib = grab({ "Andon6" }) -- 灯りの紙。消えた時は、光らせない
	local paper = {}
	for _, o in rib do if o.Material == Enum.Material.Neon then table.insert(paper, { o, o.Color, o.Position.Z / M }) end end

	-------------------------------------------------- 空気：里の夕暮れ → 裏の闇
	local base = Set.air[6]
	local DUSK = { 17.7, 1.5, rgb(74, 66, 62), rgb(118, 104, 96), rgb(150, 128, 112), rgb(92, 70, 58) }
	local DARK = { base[4], base[5], base[6], base[7], base[2], base[3] }
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local turned = -1
	local function paint(u: number)
		if math.abs(u - turned) < 0.004 then return end
		turned = u
		Lighting.ClockTime, Lighting.Brightness = u < 0.5 and DUSK[1] or DARK[1], (DUSK[2] :: number) + ((DARK[2] :: number) - (DUSK[2] :: number)) * u
		Lighting.Ambient, Lighting.OutdoorAmbient = DUSK[3]:Lerp(DARK[3], u), DUSK[4]:Lerp(DARK[4], u)
		if air then air.Color, air.Decay = DUSK[5]:Lerp(DARK[5], u), DUSK[6]:Lerp(DARK[6], u) end
		for _, q in town do
			q[1].Color = q[2]:Lerp(rgb(26, 23, 21), u)
			q[1].Material = u > 0.6 and Enum.Material.SmoothPlastic or Enum.Material.Neon
		end
		for _, q in lamps do q[1].Brightness = 1.5 * (1 - u) end
		veil(ura, u > 0.55 and 0 or 1)
	end

	-------------------------------------------------- 灯りを持つ手。画面の右下に、いつもある
	local hand = Props.make({ "Te6Plank", "Te6Glow", "Te6Tetsu6", "Te6Shu", "Te6Bronze", "Te6Hada6", "Te6Sode6" })
	hand.fade(1)
	for _, q in hand.list do q[1].CastShadow = false end
	local host = Fx.spot(Vector3.zero) :: any
	local beam, soft = Instance.new("SpotLight"), Instance.new("PointLight")
	beam.Color, beam.Range, beam.Angle, beam.Brightness, beam.Face, beam.Shadows, beam.Parent = WARM, 60, 72, 0, Enum.NormalId.Front, true, host
	soft.Color, soft.Range, soft.Brightness, soft.Shadows, soft.Parent = WARM, 20, 0, false, host
	local glow, up, turn, tilt = 0, 0, 0, 0 -- 灯りの強さ, 手の上がり具合, 向けている左右, 上下
	local aim: Vector3? = nil -- 手が、そっと灯りを向ける所
	local lying = Props.make({ "Gando6Plank", "Gando6Glow", "Gando6Tetsu6", "Gando6Shu", "Gando6Bronze" })
	lying.set(CFrame.new(0, -500, 0))
	local function out(): boolean return now() < (get("Dark") or 0) + 3.8 and now() > (get("Dark") or 0) or now() < (get("Hush") or 0) end
	local wet, side = nil :: Vector3?, 1
	local function carry(dt: number, r: BasePart)
		local cam = workspace.CurrentCamera
		local s = get("Step")
		local own = get("Ura") == true and phase() ~= "win" and s ~= "purge" and not st.laid
		local dark = out()
		local fightNow = X.foe() ~= nil or phase() ~= "path"
		up += ((own and not fightNow and not Hud.reading() and not Hud.note and 1 or 0) - up) * math.min(1, dt * 3)
		local flick = 1 + 0.10 * math.noise(os.clock() * 7, 3) + 0.05 * math.noise(os.clock() * 19, 8)
		glow += ((own and not dark and flick or 0) - glow) * math.min(1, dt * (dark and 14 or 5))
		beam.Brightness, soft.Brightness = glow * 3.6, glow * 0.9
		-- 灯りの向き：見ている方。手がかりが近くにあれば、少しだけ、そちらへ
		local want, wantUp = 0, 0
		if aim then
			local v = cam.CFrame:PointToObjectSpace(aim)
			if v.Z < 0 or Vector3.new(v.X, 0, v.Z).Magnitude < 9 * M then
				want = math.clamp(math.atan2(-v.X, math.max(1, -v.Z)), -0.62, 0.62)
				wantUp = math.clamp(math.atan2(v.Y, math.max(1, -v.Z)), -0.35, 0.2)
			end
		end
		turn += (want - turn) * math.min(1, dt * 1.6)
		tilt += (wantUp - tilt) * math.min(1, dt * 1.6)
		local sway = CFrame.Angles(math.sin(os.clock() * 1.3) * 0.012, turn + math.sin(os.clock() * 0.9) * 0.02, 0) * CFrame.Angles(tilt, 0, 0)
		local wide = cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
		local at = CFrame.new((Hud.touch and 0.62 or 0.98) * math.min(1.25, wide / 1.78) * 2.35, (Hud.touch and -0.62 or -1.32) - 3.2 * (1 - up) + math.sin(os.clock() * 1.7) * 0.03, -4.0)
		hand.set(cam.CFrame * at * CFrame.Angles(0, turn * 0.8, 0) * CFrame.Angles(tilt * 0.6, 0, 0))
		hand.fade(up < 0.03 and 1 or 0)
		for _, q in hand.list do if q[1].Name == "Te6Glow" then q[1].Color = rgb(28, 24, 20):Lerp(rgb(255, 178, 104), math.clamp(glow, 0, 1)); q[1].Material = glow > 0.2 and Enum.Material.Neon or Enum.Material.SmoothPlastic end end
		host.CFrame = CFrame.new(r.Position + cam.CFrame.RightVector * 1.6 + Vector3.new(0, 1.1, 0)) * cam.CFrame.Rotation * sway
		-- 自分の足あとの隣に、もう一人分、濡れた足あとが付く
		if own and not fightNow and (not wet or (r.Position - wet).Magnitude > 1.25 * M) and (not wet or Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude > 2) then
			if wet and (r.Position - wet).Magnitude < 4 * M then
				side = -side
				local f = CFrame.lookAt(wet, Vector3.new(r.Position.X, wet.Y, r.Position.Z))
				local p = f * CFrame.new(0.78 * M + side * 0.11 * M, 0, 0)
				for k, q in { { 0, 0.085, 0.15 }, { -0.13, 0.095, 0.10 }, { 0.10, 0.07, 0.08 } } do -- 土踏まずのある、裸足の形
					local o = Fx.spot(Vector3.zero, 9) :: any
					o.Shape, o.Material, o.Color, o.Transparency, o.CastShadow = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, rgb(16, 17, 18), 0.36, false
					o.Size = Vector3.new(0.02, q[2] * 1.5 * M, q[3] * 1.5 * M)
					o.CFrame = CFrame.new(p.X, Stage.y(p.Z) + 0.045 + k * 0.004, p.Z) * p.Rotation * CFrame.new(0, 0, q[1] * M) * CFrame.Angles(0, 0, math.pi / 2)
					Tween:Create(o, TweenInfo.new(8.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
				end
				if math.random() < 0.5 then Fx.sound("step_wood", p.Position, 0.10, 1.35) end
			end
			wet = r.Position
		end
	end

	-------------------------------------------------- 席に着いている、六人
	local six: { any } = {}
	local SEAT = { { -0.80, 0.92, 0 }, { 0, 0.92, 0 }, { 0.80, 0.92, 0 }, { -0.80, -0.92, 180 }, { 0.80, -0.92, 180 }, { 1.72, 0, 270 } }
	local function sit(on: boolean)
		if on and #six == 0 and X.models:FindFirstChild("nunobito") then
			for i, q in SEAT do
				local p = X.Puppet.new("nunobito")
				p:play("sit")
				p.time = i * 0.83
				p:update(0, Props.cf(q[1], -121 + q[2], Stage.h(-121), q[3]))
				table.insert(six, { p = p, cf = Props.cf(q[1], -121 + q[2], Stage.h(-121), q[3]) })
			end
		elseif not on then
			for _, q in six do q.p:destroy() end
			six = {}
		end
	end
	local blackAt = -99
	local function place()
		local s = get("Step")
		local before = s == "start" or s == "sato" or s == "ura" or s == "door" or s == "zen" or s == "rise" and os.clock() - blackAt < 0.9 or s == "wait"
		veil(feast, before and 0 or 1)
		veil(mouth, get("Hole") == true and 0 or 1)
		-- 二つの座敷。違うのは、片方の、一つだけ
		local o = get("Odd") or ""
		local room = (get("Room") or 0) > 0 and o ~= ""
		local w, kind = string.sub(o, 1, 1), string.sub(o, 3)
		for _, k in { "L", "R" } do
			local bad = room and w == k
			veil(twin["AnO" .. k], bad and kind == "andon" and 1 or 0)
			veil(twin["AnX" .. k], bad and kind == "andon" and 0 or 1)
			veil(twin["ZaO" .. k], bad and kind == "zabu" and 1 or 0)
			veil(twin["WaO" .. k], bad and kind == "wan" and 1 or 0)
			veil(twin["JiO" .. k], bad and kind == "jiku" and 1 or 0)
		end
		return room and kind == "andon" and w or nil
	end
	local function burn(dt: number, cold: string?)
		local s = get("Step")
		local black = os.clock() - blackAt < 1.7
		local dark, hush = now() < (get("Dark") or 0) + 3.8 and now() > (get("Dark") or 0), now() < (get("Hush") or 0)
		for i, q in fire do
			local on = 1
			if q[3] == "zen" and black or q[3] == "rouka" and dark or q[3] == "ana" and hush then on = 0 end
			if q[3] == "room" and cold and (q[4] < 0) == (cold == "L") then on = 0 end
			q[1].Brightness += (on * q[2] * (1 + 0.08 * math.noise(os.clock() * 5, i)) - q[1].Brightness) * math.min(1, dt * (on == 0 and 16 or 4))
		end
		for _, q in paper do
			local off = q[3] < -100 and black or q[3] > 60 and hush
			q[1].Color = off and rgb(30, 26, 22) or q[2]
			q[1].Material = off and Enum.Material.SmoothPlastic or Enum.Material.Neon
		end
		local _ = s
	end

	-------------------------------------------------- 調べる物
	add("鍛冶屋を覗く", "覗く", pt.smith, function()
		Hud.say({ "炉は、まだ熱い。槌が、金床の上に、置いたままだ。", "六郎太は、いない。" }); look("smith"); Fx.sound("anvil", nil, 0.12, 0.8)
	end, function() return get("Step") == "sato" and not has("ro") end)
	add("茶屋の縁台を見る", "見る", pt.tea, function()
		Hud.say({ "串の団子が、湯気を立てている。", "いつもは、五本。……今日は、六本ある。" }); look("tea"); Fx.sound("furin", nil, 0.3, 0.9)
	end, function() return get("Step") == "sato" and not has("dango") end)
	add("半鐘を鳴らす", "鳴らす", pt.bell, function()
		if not (has("ro") and has("dango")) then Hud.say({ "半鐘だ。鳴らせば、里の者が、集まるはずだが。", "……先に、鍛冶屋と、茶屋を見ておこう。" }) return end
		look("bell")
	end, function() return get("Step") == "sato" and get("Ura") ~= true end)
	add("名の無い家へ入る", "入る", pt.door, function() Fx.sound("creak", nil, 0.9, 0.7); look("door") end, step("door"))
	add("空いた席に着く", "座る", pt.zen, function()
		Hud.menu("七つ目の椀に、墨が、なみなみと注がれている", "六人は、顔を布で巻かれ、こちらを向いて、待っている", {
			{ "椀の墨を、飲む", function() look("drink") end },
			{ "座ったまま、口を付けない", function() look("sit") end },
			{ "まだ、座らない", function() end },
		})
	end, step("zen"))
	add("壁の紙を読む", "読む", pt.seki, function() Hud.letter("sekijun") end, step("zen", "zenOut"))
	add("奥の襖を開ける", "開ける", pt.zenOut, function() Fx.sound("creak", nil, 0.7, 0.9); look("zenOut") end, step("zenOut"))
	for _, k in { "fuL", "fuR" } do
		add(k == "fuL" and "左の襖を開ける" or "右の襖を開ける", "開ける", pt[k], function() Fx.sound("creak", nil, 0.7, 0.95); look(k) end, function() return get("Step") == "rooms" and get("Wave") == 0 end)
	end
	add("奥の半鐘を鳴らす", "鳴らす", pt.bell2, function() look("bell2") end, step("kane"))
	add("畳の穴へ下りる", "下りる", pt.hole, function() Fx.sound("creak", nil, 0.8, 0.6); look("hole") end, step("hole"))
	add("土に埋もれた帳を読む", "読む", pt.dochou, function() look("dochou"); Hud.letter("dochou") end, step("name", "last"))
	add("土の下へ、頭を下げる", "拝む", { 0, 98.6 }, function() look("last") end, step("last"))
	flag("smith", pt.smith, 1.9); flag("tea", pt.tea, 1.7); flag("bell", pt.bell, 3.1); flag("door", pt.door, 2.5); flag("zen", pt.zen, 1.1); flag("seki", pt.seki, 1.7)
	flag("zenOut", pt.zenOut, 2.2); flag("fuL", pt.fuL, 2.1); flag("fuR", pt.fuR, 2.1); flag("bell2", pt.bell2, 2.6); flag("hole", pt.hole, 1.2); flag("dochou", pt.dochou, 1.2); flag("last", { 0, 98.6 }, 1.4)
	Props.sheet(pt.seki[1], pt.seki[2], Stage.h(pt.seki[2]) + 0.03); Props.sheet(pt.dochou[1], pt.dochou[2], Stage.h(pt.dochou[2]) + 0.05)

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		sato = { "里に、帰ってきた。……誰の、声もしない。", "提灯は、灯っている。鍛冶屋の煙も、上がっている。" },
		door = { "布の者たちは、燃えて、消えた。", "通りの奥に、里には無かったはずの家が、一軒、建っている。" },
		zen = { "長い膳。六人が、席に着いている。", "座布団は、七つ。……椀は、七つ。" },
		rise = { "口を付けずに、椀を、戻した。" },
		zenOut = { "膳も、六人も、もう、どこにも無い。", "奥の襖が、少しだけ、開いている。" },
		rooms = { "左右に、そっくりの座敷が、並んでいる。" },
		rouka = { "壁から、手が、生えている。", "……灯りが消えたら、動くな。誰かが、そう言った気がした。" },
		nushi = {},
		kane = { "家の主は、梁ごと、崩れ落ちた。", "奥に、半鐘が、もう一つ、下がっている。" },
		hole = { "部屋の真ん中の畳が、抜け落ちた。", "……里の、下へ、続いている。" },
		name = { "畳が、壁にも、天井にも、続いている。" },
		last = { "名は、どこにも、残っていなかった。", "それなら、名の無いまま、連れて帰る。" },
	}
	function Q.step(s: string)
		if STEP[s] and #STEP[s] > 0 then Hud.say(STEP[s]) end
		aim = nil
		sit(s == "door" or s == "zen" or s == "rise" and os.clock() - blackAt < 0.9)
		if s == "rise" then
			task.delay(1.2, function()
				if get("Step") ~= "rise" then return end
				blackAt = os.clock()
				Fx.sound("rustle", nil, 0.8, 0.6)
				task.wait(0.8)
				sit(false)
				task.wait(1.4)
				if get("Step") == "rise" then Fx.sound("bell", nil, 0.3, 0.45); Hud.say({ "@nanashi21" }) end
			end)
		elseif s == "nushi" then Hud.say({ "@yanushi1" })
		elseif s == "name" then task.delay(3.4, function() if get("Step") == "name" and not Hud.reading() then Hud.say({ "三つの欄が、並んでいる。……手がかりは、あの帳だけだ。" }) end end)
		elseif s == "boss" then Fx.wail(0.6, true); st.raged, st.hushed = false, 0; task.delay(6.2, function() if get("Step") == "boss" then Hud.title("がしゃどくろ", "", 2.4) end end)
		elseif s == "purge" then Hud.tip("膝をついた骨に近づき、最後の一太刀で祓う（斬る）"); task.delay(1.2, function() if get("Step") == "purge" then Hud.say({ "@gasha3" }) end end) end
	end
	function Q.warp(c: any)
		if c == "zen" then Fx.sound("furin", nil, 0.2, 0.6)
		elseif c == "ana" then Fx.sound("wind_low", nil, 0.4, 0.6); Fx.wail(0.35, true)
		elseif c == "again" then Fx.sound("water", nil, 0.3, 0.7) end
	end
	function Q.event(k: string, a: any, b: any, c: any)
		if k == "k6_kane" then
			local p = a == 1 and Props.at(-3.55, -205.8, 2.6) or Props.at(0, 35.4, 2.4)
			for i = 0, 2 do task.delay(i * 0.85, function() Fx.sound("bell", p, 1, a == 1 and 0.95 - i * 0.18 or 0.6 - i * 0.05); Fx.hit(0.35 + i * 0.2) end) end
			if a == 1 then
				task.delay(1.8, function() Hud.flash(rgb(0, 0, 0), 0.05); Fx.sound("musou", nil, 0.3, 0.45) end)
				task.delay(3.2, function() Fx.wail(0.7); Hud.say({ "@nanashi20", "隣に、誰かが、立っている。……灯りを持つ手だけが、見える。" }) end)
			else task.delay(0.9, function() Fx.dust(Props.at(0, 27, 0.3), 2.2); Fx.rocks(Props.at(0, 27, 0.3), 8, 0.8); Fx.sound("slam", nil, 0.9, 0.7); Fx.hit(1) end) end
		elseif k == "k6_drink" then
			Hud.say(a >= 2 and { "気が付くと、また、部屋の入口に、立っていた。", "……飲めば、七人目に、なる。ここでは、何も、口にするな。" } or { "墨は、冷たく、何の味も、しなかった。", "……自分の名を、呼んだつもりが、声に、ならない。" })
		elseif k == "k6_same" then
			if b then Hud.say({ "同じ座敷だ。……戻ってきたのか。", "いや。左右のどちらかが、どこか一つ、違う。" })
			elseif a then Fx.sound("bell", nil, 0.25, 1.1); Hud.say({ "違う方の襖が、奥へ、続いていた。" })
			else Hud.say(c >= 2 and { "また、同じ座敷だ。", "左右を見比べろ。無い物、消えている物が、ある方の襖だ。" } or { "……元の座敷だ。こちらでは、なかった。" }) end
		elseif k == "k6_dark" then
			Fx.sound("rustle", nil, 0.7, 0.5); Fx.sound("wind_low", nil, 0.5, 0.7)
			Hud.tip("灯りが消えた。動くな"); task.delay(3.6, function() Hud.tip("") end)
			for i = 0, 5 do task.delay(0.5 + i * 0.5, function() Fx.sound("step_wood", nil, 0.16 + i * 0.04, 1.2 - i * 0.05) end) end
		elseif k == "k6_grab" then
			for i = -2, 2 do Fx.streak(a + Vector3.new(i * 1.2, 2 + math.abs(i), i % 2 == 0 and 4.6 or -4.6), a + Vector3.new(i * 0.2, 2.6, 0), 0.5, rgb(120, 112, 104), 0.5, true) end
			Fx.sound("hurt", a, 0.5, 0.8); Fx.hit(0.8)
		elseif k == "k6_hush" then
			st.hushed = (st.hushed or 0) + 1
			Hud.tip("灯りが消えた。動くな"); Fx.sound("wind_low", nil, 0.7, 0.6)
			if st.hushed == 1 then task.delay(0.9, function() Hud.say({ "@gasha1" }) end) end
			for i = 0, 3 do task.delay(1.4 + i * 0.75, function() if out() then Fx.sound("bones", nil, 0.5, 0.8 + i * 0.06) end end) end
		elseif k == "k6_moved" then
			Hud.tip("動いた音を、聞かれた"); Fx.sound("roar_gashadokuro", nil, 0.5, 1.15); task.delay(2, function() Hud.tip("") end)
		elseif k == "k6_still" then
			Fx.hit(1.2); Hud.flash(rgb(255, 190, 120), 0.45); Fx.sound("break", nil, 0.9, 0.8)
			Hud.tip("骨が、手探りのまま、崩れた。いまだ、斬り込め"); task.delay(4, function() Hud.tip("") end)
		end
	end
	function Q.open()
		task.delay(4.5, function() if get("Step") == "start" and phase() == "path" then Hud.say({ "見慣れた、里の門だ。", "……門の札の字が、読めない。" }) end end)
	end
	function Q.win()
		st.laid = true
		-- 手は、いつの間にか、いない。灯りだけが、畳の上に置いてある
		local r = X.root()
		if r then
			local f = Vector3.new(-r.Position.X * 0.25, 0, 108 * M - r.Position.Z)
			local p = r.Position + (f.Magnitude > 1 and f.Unit or Vector3.zAxis) * 2.0 * M
			local at = CFrame.lookAt(Vector3.new(p.X, Stage.y(p.Z), p.Z), Vector3.new(r.Position.X, Stage.y(p.Z), r.Position.Z)) * CFrame.Angles(0, 0.7, 0)
			lying.set(at)
			soft.Parent = Fx.spot(at.Position + Vector3.new(0, 1.2, 0)); soft.Brightness, soft.Range = 2, 26
		end
		Hud.say({ "@gasha4", "@nanashi23" })
		task.wait(9)
		Hud.say({ "灯りだけが、畳の上に、置いてある。隣には、もう、誰もいない。", "持ち手に、赤い組紐と、小さな鈴。……見覚えの、ある結び方だ。" })
		task.wait(10)
	end

	-------------------------------------------------- 道しるべ
	function Q.frame()
		local on = {} :: { [string]: string }
		if phase() == "path" and not X.foe() then
			local s = get("Step")
			if s == "sato" then
				if not has("ro") then on.smith = "鍛冶屋" end
				if not has("dango") then on.tea = "茶屋" end
				if has("ro") and has("dango") and get("Ura") ~= true then on.bell = "半鐘" end
			elseif s == "door" then on.door = "名の無い家"
			elseif s == "zen" then on.zen = "空いた席"; on.seki = "落ちた紙"
			elseif s == "zenOut" then on.zenOut = "奥の襖"
			elseif s == "rooms" and get("Wave") == 0 then on.fuL, on.fuR = "左の襖", "右の襖"
			elseif s == "kane" then on.bell2 = "奥の半鐘"
			elseif s == "hole" then on.hole = "畳の穴"
			elseif s == "name" then on.dochou = "埋もれた帳"
			elseif s == "last" then on.last = "土の下" end
		end
		for k, f in flags do f.set(on[k]) end
	end
	function Q.head(s: string)
		local late = (os.clock() - (st.stepAt or 0)) * HAYA
		if s == "start" then Hud.guide("見慣れた門", "門をくぐり、通りを奥へ")
		elseif s == "sato" then Hud.guide("誰もいない里", has("ro") and has("dango") and "通りの半鐘を鳴らす" or "鍛冶屋と、茶屋を調べる")
		elseif s == "door" then Hud.guide("裏ノ里", "通りの奥の、名の無い家へ入る")
		elseif s == "zen" then Hud.guide("六人の膳", late > 60 and "席に着いても、墨の椀には、口を付けない" or "空いている席に着く")
		elseif s == "zenOut" then Hud.guide("消えた膳", "奥の襖を開ける")
		elseif s == "rooms" and get("Wave") == 0 then
			local k = get("Room") or 0
			Hud.guide("同じ座敷", k == 0 and "左右の座敷を見て、襖を開ける" or late > 90 and "手に持つ灯りが、違う方へ、少しだけ寄っている" or ("片方だけ、どこか違う。違う方の襖を開ける（" .. (k - 1) .. "／3）"))
		elseif s == "rouka" then Hud.guide("手の廊下", "奥へ進む。灯りが消えたら、動かない")
		elseif s == "kane" then Hud.guide("家主の間", "奥の半鐘を鳴らす")
		elseif s == "hole" then Hud.guide("家主の間", "抜けた畳の穴へ、下りる")
		elseif s == "name" then Hud.guide("名寄せ", not has("dochou") and "土に埋もれた帳を読む" or late > 60 and "書ける名は、無い。何も書かずに、帳面を閉じる" or "帳面を開き、三つの欄と向き合う")
		elseif s == "last" then Hud.guide("里の下", "土の下へ、頭を下げる")
		else Hud.guide(nil) end
	end
	local AIM: { [string]: () -> { number }? } = {
		sato = function() return nil end, door = function() return pt.door end, zen = function() return pt.zen end, zenOut = function() return pt.zenOut end,
		kane = function() return pt.bell2 end, hole = function() return pt.hole end, name = function() return pt.dochou end,
		rooms = function() if (get("Room") or 0) > 0 and get("Wave") == 0 and os.clock() - (st.roomAt or 0) > 24 then return { string.sub(get("Odd") or "", 1, 1) == "L" and -5 or 5, -61 } end return nil end,
	}
	local wind = Fx.sound("wind_low", nil, 0.05, 0.8, true)
	local breath, lastRoom, hands = 0, "", 0
	local ribs: { [any]: any } = {}
	function Q.tick(r: BasePart, dt: number)
		local y = r.Position.Z / M
		local at = get("UraAt") or 0
		paint(get("Ura") == true and (at == 0 and 1 or math.clamp((now() - at - 1.7) / 0.5, 0, 1)) or 0)
		local cold = place()
		burn(dt, cold)
		if lastRoom ~= get("Odd") then lastRoom = get("Odd"); st.roomAt = os.clock() end
		local f = AIM[get("Step")]
		local p = f and f()
		aim = p and Props.at(p[1], p[2], Stage.h(p[2]) + 0.9) or nil
		carry(dt, r)
		Q.air = get("Ura") ~= true and 0.30 or y < -170 and 0.50 or y > 60 and 0.36 or 0.30
		Q.tint = get("Ura") ~= true and Color3.new(1, 0.98, 0.94) or Color3.new(0.95, 0.99, 1)
		Q.sat = get("Ura") ~= true and -0.12 or -0.30
		wind.Volume = get("Ura") == true and (y < -170 and 0.14 or 0.07) or 0.03
		for _, q in six do q.p:update(dt, q.cf) end
		-- 手の廊下では、壁の手が、こすれ合う音がする
		hands -= dt
		if y > -34 and y < 14 and hands <= 0 and get("Step") == "rouka" then hands = 0.7 + math.random() * 1.1; Fx.sound("rustle", Props.at(math.random() < 0.5 and -1.5 or 1.5, y + math.random(-5, 5), 1 + math.random()), 0.35, 0.6 + math.random() * 0.3) end
		breath -= dt
		if get("Ura") == true and not X.foe() and breath <= 0 then breath = 14 + math.random() * 16; Fx.wail(0.16, true) end
		-- がしゃどくろ：あばらの奥に、青い火が燃えている
		for _, m in X.Mobs.list do
			if m.kind == "gashadokuro" then
				if not ribs[m] then
					local o = Fx.spot(Vector3.zero)
					local g = Instance.new("PointLight")
					g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = PALE, 46, 0, false, o
					ribs[m] = { o, g, Fx.embers(o, rgb(110, 190, 230), 0), m.o }
				end
				local q = ribs[m]
				q[1].Position = m.p:at("Chest").Position
				q[2].Brightness += ((m.alive and (out() and 4.2 or 2.6) * (1 + 0.25 * math.noise(os.clock() * 4, 2)) or 0) - q[2].Brightness) * math.min(1, dt * 4)
				q[3].Rate = m.alive and 26 or 0
				if m.alive and not st.raged and m.hp > 0 and m.hp < m.o:GetAttribute("Max") * 0.5 then st.raged = true; Hud.say({ "@gasha2" }) end
			end
		end
		for m, q in ribs do if not q[4].Parent then q[1]:Destroy(); ribs[m] = nil end end
	end
	function Q.reset() turned = -1; st.raged, st.hushed, st.laid = false, 0, false; lying.set(CFrame.new(0, -500, 0)); sit(false); blackAt = -99 end
	Props.lamps(); paint(0); place()
	return Q
end
