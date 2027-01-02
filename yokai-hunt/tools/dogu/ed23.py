import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/shared/Config.luau',("""	under = 9, fell = { need = 800""","""	-- 登り筋：{ 骨（* は左右）, 体の外へ, 高さ, 前後（−が前）, 面の向き 外・上 }。join: 背のどこへ出るか。back: { 骨, 高さ, 前後, 半分の幅 }
	climb = { grab = 3.4, head = 6, patience = 6.5, linger = 13, shake = "whirl", throw = 1.30, weak = 1.6,
		legs = {
			{ join = 7.0, at = { { "FPaw*", 0.45, 0.06, -0.44 }, { "FLower*", 0.31, 0.34, -0.36 }, { "FLower*", 0.35, 0.52, -0.36 }, { "FUpper*", 0.49, 0.68, -0.38 }, { "Chest", 0.44, 0.88, -0.38 }, { "Chest", 0.42, 1.08, -0.36 }, { "Neck", 0.46, 1.25, -0.34 }, { "Head", 0.46, 1.42, -0.32 }, { "Head", 0.40, 1.57, -0.30, 1, 0.3 }, { "Head", 0.29, 1.70, -0.30, 1, 0.7 } } },
			{ join = 2.0, at = { { "HPaw*", 0.46, 0.06, 0.60 }, { "HMeta*", 0.36, 0.30, 0.58 }, { "HLower*", 0.42, 0.46, 0.56 }, { "HUpper*", 0.54, 0.58, 0.54 }, { "HUpper*", 0.50, 0.72, 0.52 }, { "Rump", 0.47, 0.90, 0.48 }, { "Rump", 0.44, 1.06, 0.46 }, { "Rump", 0.39, 1.18, 0.44, 1, 0.3 }, { "Rump", 0.30, 1.29, 0.42, 1, 0.8 } } },
		},
		back = { { "Rump", 1.30, 0.62, 0.14 }, { "Rump", 1.37, 0.42, 0.17 }, { "Spine", 1.375, 0.22, 0.16 }, { "Chest", 1.50, 0.06, 0.13 }, { "Neck", 1.63, -0.06, 0.12 }, { "Head", 1.72, -0.16, 0.13 }, { "Head", 1.77, -0.30, 0.15 }, { "Head", 1.78, -0.45, 0.15 }, { "Head", 1.78, -0.58, 0.11 } },
	},
	under = 9, fell = { need = 800"""))
ed('rbx/src/client/Hud.luau',("""(Hud.novice and "いま「見切」" or "見切") or "避") .. (touch and "" or kind == "parry" and "　F" or "　Space"))""","""(Hud.novice and "いま「見切」" or "見切") or kind == "jump" and "跳" or "避") .. (touch and "" or kind == "parry" and "　F" or kind == "jump" and "　Ctrl" or "　Space"))"""),
("""		if name == "jump" then o.Visible = false end -- 置き場所が決まるまで出さない
""",""),
("""	for _, q in Hud.pad or {} do q.o.Visible = false end
""","""	for n, q in Hud.pad or {} do q.o.Visible = n == "jump" end
"""),
("""-- 続けて当てた数
""","""-- つかめる物が近い：「跳」が金に灯る
function Hud.grip(on: boolean)
	local b = Hud.pad and Hud.pad.jump
	if not b or b.grip == on or cued == "jump" then return end
	b.grip = on
	b.ring.ImageColor3, b.glow.ImageColor3, b.glow.ImageTransparency = on and GOLD or PAPER, GOLD, on and 0.35 or 1
end
-- 続けて当てた数
"""))
ed('rbx/src/client/Main.client.luau',
("local Zoom = require(","local Climb = require(script.Parent:WaitForChild(\"Climb\"))\nlocal W = Climb.new() -- 自分の、跳ぶ・登る\nlocal Zoom = require("),
("""	st.lunge = 0
	if s and r and (fighting()""","""	st.lunge = 0
	if s and W.ride then st.face = nil elseif s and r and (fighting()"""),
("""	if st.mode == "down" then return false end
	if st.mode == "free" then return true end""","""	if st.mode == "down" or W:busy() then return false end
	if st.mode == "free" then return true end"""),
("""		if not fighting() or st.mode == "down" or st.name == "ougi" or musou() then return end
""","""		if not fighting() or st.mode == "down" or st.name == "ougi" or musou() or W:busy() then return end
		if W.ride then Hud.tip("背の上では、奥義は使えない"); task.delay(3, function() Hud.tip("") end) return end
"""),
("""		if st.mode == "free" and (me:GetAttribute("Drinks")""","""		if st.mode == "free" and not W:busy() and (me:GetAttribute("Drinks")"""),
("""Hud.press.dodge = function(d) if d then try("dodge") end end
""","""Hud.press.dodge = function(d)
	if not d then return end
	local r, h = root()
	if r and h and W.ride and W.ride.on == "leg" then W:off(r, h) else try("dodge") end
end
local function perch(where: string) local q = W.ride; Act:FireServer("perch", where, q and q.mob and q.src.id or 0) end
Hud.press.jump = function(d)
	local r, h = root()
	if not d or not r or not h or st.mode ~= "free" and not W:top() or st.name == "ougi" or After.on or Hud.choosing() or closing() and not W.ride then return end
	local got = W:press(r, h, phase() == "path" and Mobs.list or nil)
	if got == "grab" then
		if st.drawn then st.drawn = false; Act:FireServer("sheathe", now()) end
		perch("leg")
	elseif got == "off" then perch("") end
end
"""),
("""[Enum.KeyCode.Space] = "dodge", """,""" [Enum.KeyCode.Space] = "dodge", [Enum.KeyCode.LeftControl] = "jump", [Enum.KeyCode.ButtonR1] = "jump", """.strip()+' '),
("""local function judge(r: BasePart)
	if not plan or""","""local function judge(r: BasePart)
	if W:over() and st.mode == "free" and plan and plan.attack and (function() for _, h in C.attacks[plan.attack].hits do if (h.kind == "ring" or h.kind == "lines") and Rules.clipTime(plan, now()) > h.from then return true end end return false end)() then return end -- 地を這う波を跳び越えた
	if not plan or"""),
("""	if st.mode == "down" then return end
	for _, m in Mobs.list do""","""	if st.mode == "down" or W.ride then return end
	for _, m in Mobs.list do"""),
("""		for hi, h in a.hits do
			local key = m.plan.id .. ":" .. hi
			local cx, cz = Rules.center""","""		for hi, h in a.hits do
			if (h.kind == "ring" or h.kind == "lines") and W:over() then continue end -- 地を這う波は、跳び越えられる
			local key = m.plan.id .. ":" .. hi
			local cx, cz = Rules.center"""),
("""local function mobCue(r: BasePart, mark: boolean?): (string?, number?)
""","""local function mobCue(r: BasePart, mark: boolean?): (string?, number?)
	if W.ride then
		local m = W.ride.src
		local c = m.def and m.def.climb
		if c and W:top() and m.plan.clip == c.shake and m.e < c.throw then return "jump", math.clamp(1 - m.e / c.throw, 0, 1) end
		return nil
	end
"""),
("""	local dist = (r.Position - foeCF.Position).Magnitude / M
	local face: number? = nil""","""	local dist = W.ride and 3 or (r.Position - foeCF.Position).Magnitude / M
	local face: number? = nil"""),
("""		if s and st.t >= s.from and st.t <= s.to and phase() == "path" then -- 一振りで""","""		if s and W:top() then -- 背の上：足元へ刃を入れる
			local m = W.ride.src
			if not st.hitDone and st.t >= (s.from + s.to) / 2 and m.alive and not m.over then
				st.hitDone = true
				local pos = r.Position + r.CFrame.LookVector * 0.5 * M - Vector3.new(0, 2.3, 0)
				Hit:FireServer(st.name, "body", pos, m.id)
				local _, stop = bite(r, pos, false)
				m.freeze = stop * 0.5
				Fx.motes(W:head() and "ember" or "ash", pos, r.CFrame.LookVector, W:head() and 1.6 or 0.9)
			end
		elseif s and st.t >= s.from and st.t <= s.to and phase() == "path" then -- 一振りで"""),
("""		if st.drawn and lock and fighting() then face = Rules""","""		if st.drawn and lock and fighting() and not W.ride then face = Rules"""),
("""	if phase() == "path" or Stage.n > 1 then -- 二章からは""","""	if W.ride then return end
	if phase() == "path" or Stage.n > 1 then -- 二章からは"""),
("""	local huge = aim and foe and foe.def.giant and not Zoom.first
""","""	if W.ride then aim = false; if W.ride.turned then yaw += W.ride.turned end end
	local huge = aim and foe and foe.def.giant and not Zoom.first
	if W.ride and W.ride.on ~= "top" and W.ride.n and os.clock() - (st.hand or -9) > 1 then yaw += Rules.wrap(Rules.yawTo(-W.ride.n.X, -W.ride.n.Z) - yaw) * math.min(1, dt * 4) end -- 登る間は、面の方を見る
"""),
("""or foe and foe.def.mid and 15 or 13.5) * grown() or 11""","""or foe and foe.def.mid and 15 or 13.5) * grown() or W.ride and W.ride.mob and 17 or 11"""),
("""			if h.Health > 0 then control(q, h, dt); settle(); judge(q); judgeMobs(q) end
			legs = locomote(a, q, dt, st.drawn, st.mode == "free")
			a.puppet:wield(p:GetAttribute("Blade") or "mumei")
			a.tilt = nil
""","""			if h.Health > 0 then
				local at = st.mode == "act" and q.Position or nil
				control(q, h, dt)
				ride(q, h, dt, at)
				settle(); judge(q); judgeMobs(q)
			end
			local held = false
			if st.mode == "free" or W.air then legs, held = W:pose(a.puppet, st.drawn or st.mode ~= "free") end
			if not held then legs = locomote(a, q, dt, st.drawn, st.mode == "free") end
			a.puppet:wield(p:GetAttribute("Blade") or "mumei")
			a.tilt = nil
"""),
("""			legs = locomote(a, q, dt, p:GetAttribute("Drawn") == true, os.clock() > (a.free or 0) and not p:GetAttribute("Down"))
""","""			local calm, held = os.clock() > (a.free or 0) and not p:GetAttribute("Down"), false
			if calm then legs, held = Climb.other(a, a.puppet, q, p:GetAttribute("Perch"), p:GetAttribute("Drawn") == true, dt) end
			if not held then legs = locomote(a, q, dt, p:GetAttribute("Drawn") == true, calm) end
"""),
("""	if a.player == me and r.Anchored then sp = 0 end
""","""	if a.player == me then if r.Anchored then sp = 0 elseif W.ride then sp = W.ride.v or 0; v = r.CFrame.LookVector * sp end end
"""),
("""local function control(r: BasePart, h: Humanoid, dt: number)
""","""-- 背に乗っている間：場所を決め、気づかれたら振り落とされる
local function ride(r: BasePart, h: Humanoid, dt: number, at: Vector3?)
	local got = W:step(r, h, dt, at)
	if got == "top" then perch("back") elseif got == "lost" or got == "off" or got == "stand" then perch("") end
	local q = W.ride
	local say = ""
	if q and q.mob then
		local m, c = q.src, q.src.def.climb
		local shake = m.plan.clip == c.shake
		if q.on == "leg" then say = Hud.touch and "「跳」で勢いよく登る　「避」で飛び降りる" or "Ctrl 勢いよく登る　Space 飛び降りる"
		elseif q.on == "top" then
			local head = W:head()
			if head ~= q.head then q.head = head; perch(head and "head" or "back") end
			q.cling = shake and st.mode == "free" and h.MoveDirection.Magnitude < 0.1
			q.still = shake and m.e > c.throw * 0.55
			if q.cling and st.drawn then st.drawn = false; Act:FireServer("sheathe", now()) end
			if shake and not q.warned then q.warned = true; Fx.sound("roar_" .. m.kind, m.spot, 0.8, 1.15); Fx.hit(0.8); Hud.flash(nil, 0.8) elseif not shake then q.warned = nil end
			say = shake and "気づかれた！　振り落とされる前に「跳」で降りろ" or head and "頭の上だ。いまのうちに斬れ" or "背を伝って、頭へ進め"
			if shake and m.e >= c.throw then
				local id, src = m.plan.id, m.cf.Position
				W:throw(r, h, (m.p:at("Head") :: CFrame).RightVector * (math.random() < 0.5 and 1 or -1) + m.cf.LookVector * 0.5)
				perch("")
				judged[id .. ":1"] = true
				Struck:FireServer(id, 1, "hit")
				knocked(m.def.attacks[m.plan.attack].hits[1].dmg, src, "throw")
				Fx.hit(1.2)
			end
		end
	elseif not W.air and phase() == "path" and st.mode == "free" then
		st.gripT = (st.gripT or 0) - dt
		if st.gripT <= 0 then st.gripT = 0.15; st.grip = (W:near(r.Position, Mobs.list)) ~= nil end
	end
	if q or W.air then st.grip = false end
	Hud.grip(st.grip == true)
	if st.grip and foe and foe.def.climb and (st.taught or 0) < 3 then say = Hud.touch and "「跳」で、脚をよじ登れる" or "Ctrl で、脚をよじ登れる" end
	if say ~= (st.say or "") then
		if q and st.say and string.find(st.say, "よじ登れる") then st.taught = (st.taught or 0) + 1 end
		st.say = say
		Hud.tip(say)
	end
end
local function control(r: BasePart, h: Humanoid, dt: number)
"""))
ed('rbx/src/server/Mobs.luau',("""	for _, t in targets() do
		local q = t.Position
		if r and""","""	local all, low = targets(), {}
	for _, t in all do local w = t.Parent and Mobs.perch[t.Parent.Name]; if not (w and w.id == m.uid) then table.insert(low, t) end end
	for _, t in #low > 0 and low or all do -- 背に乗った人は、下に誰かいる間は狙わない
		local q = t.Position
		if r and"""),
("""-- 大獅子の一手。返り値""","""-- 背に人が乗っている：しばらくすると気づき、頭を振り回して落とす。climb のある相手なら、どれでも使える
local function shed(m: any): boolean
	local c = m.def.climb
	if not c or m.plan.clip == "kneel" then return false end
	local head, back = nil :: number?, nil :: number?
	for _, w in Mobs.perch do
		if w.id ~= m.uid then continue end
		if w.on == "head" then head = math.min(head or w.t, w.t) end
		if w.on ~= "leg" then back = math.min(back or w.up, w.up) end
	end
	if not (head and clock() - head > c.patience / (m.rage and 1.35 or 1) or back and clock() - back > c.linger) then return false end
	for i, a in m.def.attacks do
		if a.clip == c.shake then
			local _, _, cur = where(m)
			attack(m, i, { yaw1 = cur })
			m.nextA = clock() + rng:NextNumber(0.8, 1.4) * Mobs.level.pace
			return true
		end
	end
	return false
end
-- 大獅子の一手。返り値"""),
("""		if d.giant and giant(m, dist, yaw) then continue end""","""		if shed(m) then continue end
		if d.giant and giant(m, dist, yaw) then continue end"""),
("""function Mobs.face(m: any, pos: Vector3, extra: number?): boolean
""","""function Mobs.face(m: any, pos: Vector3, extra: number?, who: string?): boolean
	local w = who and Mobs.perch[who]
	if w and w.id == m.uid and w.on == "head" then return true end -- 頭の上からなら、いつでも刃が通る
"""),
("""local function busy(m: any): number
""","""-- 頭の上からの太刀の重み
function Mobs.crown(m: any, who: string): number
	local w = Mobs.perch[who]
	return w and w.id == m.uid and w.on == "head" and m.plan.clip ~= "kneel" and m.def.climb.weak or 1
end
local function busy(m: any): number
"""))
s=open('rbx/src/server/Mobs.luau').read(); i=s.index('Mobs.live'); print(s[max(0,i-300):i+200])
ed('rbx/src/server/Main.server.luau',("""(s and Mobs.face(m, pos) or""","""(s and Mobs.face(m, pos, nil, p.Name) or"""),
("""Rules.damage(C, dmg * g.atk * edge(p, h, name, id, pos), might(p, h, name), false), s and""","""Rules.damage(C, dmg * g.atk * edge(p, h, name, id, pos) * (s and Mobs.crown(m, p.Name) or 1), might(p, h, name), false), s and"""),
("""Act.OnServerEvent:Connect(function(p, name) if name == "seen" ""","""-- 大きな妖怪の体に乗った・降りた。位置を確かめてから、覚えておく
Act.OnServerEvent:Connect(function(p, name, on, id)
	if name ~= "perch" or not hunters[p] then return end
	local r = rootOf(p)
	local m = typeof(id) == "number" and Mobs.live[id]
	local old = Mobs.perch[p.Name]
	local ok = m and r and m.def.climb and (on == "leg" or on == "back" or on == "head")
	if ok then
		local x, z = Mobs.where(m)
		local y = (r.Position.Y - Stage.y(r.Position.Z)) / M
		ok = Vector3.new(r.Position.X - x, 0, r.Position.Z - z).Magnitude < (m.def.reach or 10) * 1.3 * M and (on == "leg" or y > m.def.climb.back[3][2] * m.def.size * 0.25)
	end
	Mobs.perch[p.Name] = ok and { id = id, on = on, t = clock(), up = old and old.id == id and old.on ~= "leg" and old.up or clock() } or nil
	p:SetAttribute("Perch", ok and on or nil)
end)
Players.PlayerRemoving:Connect(function(p) Mobs.perch[p.Name] = nil end)
Act.OnServerEvent:Connect(function(p, name) if name == "seen" """))
