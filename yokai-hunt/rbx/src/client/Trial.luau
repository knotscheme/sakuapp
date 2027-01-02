--!strict
-- 試し斬り：鍛冶場で選んだ刀を、藁人形を相手に振って見せる。太刀 → 溜め斬り → 奥義 → 無双
-- 型・効果・時刻は戦いと同じ物（Swing / Spirit / Config）を使う。まだ打っていない刀も見られる
local RS, Run = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local C, Rules, Forge, Dummy, V = require(Shared.Config), require(Shared.Rules), require(Shared.Forge), require(Shared.Dummy), require(Shared.Village)
local M = C.M
local S: { [string]: any } = C.slash :: any
local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
local Hud, Type, Fx, Puppet, Style, Cut, Swing, Spirit, Grand = part("Hud"), part("Type"), part("Fx"), part("Puppet"), part("Styles"), part("Cut"), part("Swing"), part("Spirit"), part("Grand")
local make, px, pic = Hud.make, Hud.px, Hud.pic
local Trial = { on = false, stage = nil :: (() -> CFrame)? }
local PAPER, INK, GOLD, DIM, WINE = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(214, 172, 96), Color3.fromRGB(168, 162, 150), Color3.fromRGB(70, 22, 18)
local KEY = "trial"
local UP = 2.8 -- 地面から体の中心まで（stud）
local ORDER = { "all", "slash", "heavy", "ougi", "musou" }
local LABEL = { all = "通し", slash = "太刀", heavy = "溜め斬り", musou = "無双", ougi = "奥義" }
local HOW = Hud.touch and { slash = "「斬る」を続けて押す", heavy = "「斬る」を長く押して、離す", ougi = "気が満ちたら「奥義」", musou = "奥義のあと、十秒間つづく" }
	or { slash = "左クリックを続けて押す", heavy = "左クリックを長く押して、離す", ougi = "気が満ちたら E", musou = "奥義のあと、十秒間つづく" }
local WITH = {
	mumei = "二つの影が、同じ太刀をなぞる", shiranagashi = "三体の形代が、代わる代わる斬り込む", uemura = "四匹の餓鬼が、一斉に喰らいつく",
	honeshigure = "唐傘が舞い、骨が遅れて降る", tsujikaze = "三匹の鎌鼬が、斬りながら駆け抜ける", yakusoku = "赤鬼が背後に立ち、金棒を振るう",
	nureba = "二羽の烏天狗が、空から交互に襲いかかる", yamaoroshi = "大天狗が宙に立ち、扇で嵐を起こす",
	kaminari = "稲妻が刃を離れず、締めの太刀ごとに雷が落ちる", naraku = "青い火が噴きつづけ、地の底の力が倍の速さで溜まる", namidaame = "花吹雪の中で、雨が倍の速さで刻まれる", ieji = "炎の車輪が、締めの太刀ごとに駆ける",
	meigen = "夜鳴きが横に並び、太刀に合わせてかみつき、弦の尾で払う",
	jusanya = "段数えが横に並び、太刀に合わせて噛み、首で薙ぐ",
	mukaebi = "赤い提灯の間を、面をかぶった火の狐が二匹、駆けて噛みつく", yugane = "点呼が後ろに立ち、太刀に合わせて名を呼ぶ",
	mizukagami = "二匹の河童と水の影が、太刀に続く", yonaki = "牛鬼が背後を這い、毒が倍の速さで回る", kumoi = "黒雲から鵺が降り、三太刀ごとに猿・虎・蛇と雷が走る", kaeribi = "足元から海坊主が現れ、灯りが倍の速さで強くなる", muen = "がしゃどくろが横に立ち、肋骨が太刀を追って閉じる", shirasawari = "左右に障子が立ち並び、影の手が太刀に合わせて伸びる", yatsuka = "土蜘蛛が横に這い、岩の爪が太刀を追って突き上がる", wadachi = "朧車が横に並び、火の車輪が太刀を追って走る", hataori = "二体の糸繰り人形が舞い、糸が倍の速さで掛かる", pc = "機神が肩ごしに立ち、バグが倍の速さで溜まる", kyubi = "九尾の狐が駆けつけ、狐火が倍の速さでともる", yuibi = "灯籠が六つまわりを巡り、太刀に合わせて飛ぶ", hyoka = "骨女が打掛をひるがえして舞い、椿が二つずつ咲く", guren = "鬼の腕が地を割って生え、太刀に合わせて叩き、裂く", hatsuhi = "大獅子がたてがみを振り、熱が倍の速さでこもる",
} :: { [string]: string }
local Glitch = require(script.Parent:WaitForChild("Glitch")) :: any
local Kaeri = require(script.Parent:WaitForChild("Kaeri")) :: any
local Sanju = require(script.Parent:WaitForChild("Sanju")) :: any
local Yugane = require(script.Parent:WaitForChild("Yugane")) :: any
local Shinken = require(script.Parent:WaitForChild("Shinken")) :: any
local Kamigami = require(script.Parent:WaitForChild("Kamigami")) :: any
local Meigen = require(script.Parent:WaitForChild("Meigen")) :: any
local Jusanya = require(script.Parent:WaitForChild("Jusanya")) :: any
local BUD: { [string]: boolean } = { hyoka = true, yuibi = true, wadachi = true, yatsuka = true, muen = true, shirasawari = true, guren = true, mukaebi = true } -- 斬った所に、何かが残る刀
local COUNT = { "一", "二", "三", "四", "五" }

---------------------------------------------------------------- 画面
local gui = make("ScreenGui", { Name = "Trial", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 2, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local black = make("ScreenGui", { Name = "TrialDark", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 1, Enabled = false }, Hud.gui.Parent)
local dip = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, black)
local function text(o: any): any o.size = px(o.size); o.color = o.color or PAPER; return Type.new(gui, o) end
local name = text({ size = 40, font = "b", align = 0, pos = UDim2.fromOffset(px(26), px(56)), z = 4 })
local line = text({ size = 14, align = 0, pos = UDim2.fromOffset(px(30), px(108)), color = DIM, z = 4 })
local state = text({ size = 13, align = 0, pos = UDim2.fromOffset(px(30), px(131)), color = GOLD, z = 4 })
local art = text({ size = 24, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -px(84)), z = 4 })
local tell = text({ size = 14, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -px(62)), color = DIM, z = 4 })
local function button(s: string, at: UDim2, anchor: Vector2, w: number, h: number, go: () -> ()): any
	local o = make("TextButton", { AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(px(w), px(h)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, gui)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.12, ZIndex = 3 }, o)
	local t = Type.new(o, { ruby = false, size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 4 }):set(s)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local tabs: { [string]: any } = {}
for i, k in ORDER do tabs[k] = button(LABEL[k], UDim2.new(0.5, px((i - 3) * 100), 1, -px(14)), Vector2.new(0.5, 1), 98, 40, function() Trial.show(k) end) end
button("前の刀", UDim2.new(0, px(12), 1, -px(14)), Vector2.new(0, 1), 92, 40, function() Trial.step(-1) end)
button("次の刀", UDim2.new(1, -px(12), 1, -px(14)), Vector2.new(1, 1), 92, 40, function() Trial.step(1) end)
button("戻る", UDim2.new(1, -px(12), 0, px(14)), Vector2.new(1, 0), 92, 36, function() Trial.close() end)

---------------------------------------------------------------- 舞台
local cur: any = nil
local function box(p: any, b: any, parent: Instance): any
	p.Size = Vector3.new(b[5], b[7], b[6]) * M
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = parent
	return { p = p, off = CFrame.new(Vector3.new(-b[2], b[4], b[3]) * M) }
end
local function build(base: CFrame): any
	local f = Instance.new("Folder")
	f.Name = "Trial"
	f.Parent = workspace
	local bits = RS:WaitForChild("Models"):FindFirstChild("Bits")
	local doll = base * CFrame.Angles(0, math.pi, 0) -- 正面を、こちらへ向ける
	local d = { top = {}, low = {}, sway = 0, turn = 0, vs = 0, vt = 0, cut = nil :: number? }
	for n, b in Dummy.mesh :: any do
		local src = bits and bits:FindFirstChild(n)
		if src then table.insert(string.sub(n, -1) == "T" and d.top or d.low, box(src:Clone(), b, f)) end
	end
	for _, l in { { "LampPlank", -2.7, 1.5 }, { "LampGlow", -2.7, 1.5 }, { "LampPlank", 2.9, 1.9 }, { "LampGlow", 2.9, 1.9 } } do -- 藁人形の奥に、灯りを二つ
		local src, b = bits and bits:FindFirstChild(l[1]), (V.mesh :: any)[l[1]]
		if src and b then local q = box(src:Clone(), b, f); q.p.CFrame = base * CFrame.new(l[2] * M, 0.67 * M, -l[3] * M) * q.off end
	end
	local lights = {}
	for _, l in { { -2.7, 0.4, 1.5, Color3.fromRGB(255, 166, 92), 1.6, 15 }, { 2.9, 0.4, 1.9, Color3.fromRGB(255, 166, 92), 1.6, 15 }, { 3.0, 2.8, -2.4, Color3.fromRGB(255, 226, 196), 1.0, 22 }, { -3.0, 3.0, 2.4, Color3.fromRGB(150, 196, 226), 1.8, 22 } } do
		local s = Fx.spot(base * (Vector3.new(l[1], l[2], -l[3]) * M))
		local g = Instance.new("PointLight")
		g.Color, g.Brightness, g.Range, g.Shadows, g.Parent = l[4], l[5], l[6], false, s
		table.insert(lights, s)
	end
	return { folder = f, dummy = d, lights = lights, doll = doll }
end
local chaff = Fx.straw -- 藁しべが散る
-- 斬られて揺れる。way: 刃の走った向き
local function knock(k: number, way: number) local d = cur.dummy; d.vs += k; d.vt += way * k * 0.8 end
local CUTDIR = Vector3.new(0.766, -0.643, 0) -- 切り口に沿って、ずれ落ちる向き（藁人形の右肩から左の腰へ）
local function dummyStep(d: any, base: CFrame, dt: number)
	d.vs += (-d.sway * 190 - d.vs * 7) * dt; d.vt += (-d.turn * 150 - d.vt * 6) * dt
	d.sway += d.vs * dt; d.turn += d.vt * dt
	local tilt = base * CFrame.Angles(math.rad(math.clamp(d.sway, -14, 14)), math.rad(math.clamp(d.turn, -16, 16)), 0)
	for _, q in d.low do q.p.CFrame = (string.find(q.p.Name, "Stone") and base or tilt) * q.off end
	local top = tilt
	if d.cut then
		d.cut += dt
		local t = d.cut - 0.42 -- 一呼吸おいてから、ずれる
		if t > 0 then
			local slide = math.min(0.34, 0.9 * t * t + 0.10 * t)
			local u = math.max(0, t - 0.52)
			local fall = math.min(1, u / 0.46)
			local p = CUTDIR * slide + Vector3.new(0.34 * fall, 0, 0)
			local c = Vector3.new(0.27, 1.5, 0) -- 上半分の重心あたりで回る
			local y = fall < 1 and -4.9 * u * u or 0
			local rest = Vector3.new(0, 0.21 - (c.Y + p.Y), 0)
			if fall >= 1 or y < rest.Y then y = rest.Y end
			top = tilt * CFrame.new((c + p + Vector3.new(0, y, 0)) * M) * CFrame.Angles(math.rad(-87 * fall), 0, math.rad(-12 * math.min(1, t / 0.5) - 34 * fall)) * CFrame.new(-c * M)
			if fall >= 1 and not d.down then
				d.down = true
				local g = base * (Vector3.new(0.95, 0.1, 0) * M)
				Fx.dust(g, 1.3); chaff(g + Vector3.new(0, 1, 0), 1.6); Fx.sound("stamp", g, 0.9, 0.7)
			end
			if not d.slid then d.slid = true; Fx.sound("rustle", base.Position + Vector3.new(0, 4, 0), 0.9, 0.7); chaff(base * (Vector3.new(0, 1.15, 0) * M), 1.2) end
		end
	end
	for _, q in d.top do q.p.CFrame = top * q.off end
end

---------------------------------------------------------------- 型を順に見せる
local function later(sec: number, fn: () -> ()) table.insert(cur.wait, { sec, fn }) end
local function rate(n: string): number return S[n].speed * Forge.swords[cur.id].speed / 100 * cur.quick * (cur.hot and C.musou.of[cur.id].speed or 1) end
local function mid(): Vector3 return cur.base.Position + Vector3.new(0, 1.18 * M, 0) end
local function caption(a: string, b: string) art:set(a); tell:set(b); art:show(0); tell:show(0); art:fade(1, 0.3); tell:fade(1, 0.5) end
local function play(k: string) -- 一つの見せ場の手順
	local L, id = {}, cur.id
	local function chain(): number
		local n, c = C.first[id], 0
		repeat c += 1; table.insert(L, { "slash", n }); n = S[n].next until n == C.first[id]
		return c
	end
	if k == "slash" then local c = chain(); if id == "yonaki" or id == "kyubi" then chain() elseif id == "jusanya" or id == "meigen" then chain(); chain() end; if id == "hataori" or id == "hatsuhi" or id == "kaeribi" or id == "kumoi" or id == "yugane" or id == "jusanya" or id == "meigen" or Shinken.list[id] or BUD[id] or id == "pc" then table.insert(L, { "charge" }); table.insert(L, { "heavy", "heavy" }) end; if id == "kyubi" then chain() end; caption(LABEL.slash .. "　" .. COUNT[c] .. "連", HOW.slash)
	elseif k == "heavy" then if id == "hataori" or id == "hatsuhi" or id == "kaeribi" or id == "kumoi" or id == "yugane" or id == "jusanya" or id == "meigen" or Shinken.list[id] or BUD[id] or id == "pc" then chain() end; table.insert(L, { "charge" }); table.insert(L, { "heavy", "heavy" }); caption(LABEL.heavy, HOW.heavy)
	elseif k == "musou" then L = { { "wake" } }; chain(); chain(); caption("", "")
		later(0.5, function() caption(LABEL.musou .. "　" .. C.musou.of[id].name, WITH[id] .. "　／　" .. HOW.musou) end)
	else L = { { "ougi" } }; caption(LABEL.ougi .. "　" .. C.ougi.of[id].name, HOW.ougi) end
	table.insert(L, { "rest" })
	cur.list, cur.n, cur.k = L, 0, k
end
local function reset() -- 立ち位置と藁人形を、元に戻す
	local d = cur.dummy
	d.cut, d.down, d.slid, d.sway, d.turn, d.vs, d.vt = nil, nil, nil, 0, 0, 0, 0
	if cur.fx then cur.fx.stop(); cur.fx = nil end
	if cur.ou then cur.ou.off = true; Grand.clear(cur.ou); cur.ou = nil end
	Spirit.drop(KEY); Kaeri.drop(KEY); Sanju.drop(KEY); Yugane.drop(KEY)
	cur.hot, cur.step, cur.list, cur.wait, cur.drag, cur.view, cur.pile, cur.fire, cur.weave, cur.heat, cur.hana = false, nil, nil, {}, 0, nil, nil, 0, 0, 0, {}
	cur.p.freeze = 0
	cur.r.CFrame = CFrame.lookAt(cur.base * Vector3.new(0, UP, 2.5 * M), cur.base * Vector3.new(0, UP, 0))
	cur.p:wield(cur.id); cur.p:deck((require(Shared.Omen) :: any).now(game:GetService("Players").LocalPlayer, cur.p.skin or ""), game:GetService("Players").LocalPlayer.UserId)
	cur.p:play(Style[cur.id].guard, { fade = 0, restart = true })
end
local function start(q: any)
	local p, r, y = cur.p, cur.r, Style[cur.id]
	local a: any = { k = q[1], name = q[2], s = q[2] and S[q[2]], t = 0 }
	cur.step = a
	if a.k == "slash" or a.k == "heavy" then
		local n, s = a.name, a.s
		local sp = rate(n)
		if a.k == "heavy" then a.t = C.charge.start; Fx.sound("draw", r, 0.5, 1.25); if cur.fx then cur.fx.stop(); cur.fx = nil end else Fx.sound("rustle", r, 0.5) end
		p:play(n, { from = a.t, speed = sp, fade = 0.1, restart = true })
		a.lv = a.k == "heavy" and 3 or 0
		a.rx, a.rz = Rules.root(Puppet.load("hero", n), a.t)
		a.go = math.max(0, (r.Position - cur.base.Position - Vector3.new(0, UP, 0)).Magnitude / M - 1.8)
		if cur.hot then
			Spirit.strike(KEY, s.step, s.last, n, sp)
			local w = C.musou.of[cur.id]
			if w.hand then later(w.hand[3], function() local big = Swing.hand(mid() + Vector3.new(math.random(-6, 6) / 10, math.random(-4, 6) / 10, 0), y, function() return p:at("Chest").Position end); knock(big and 95 or 45, 1); chaff(mid(), big and 1.2 or 0.6) end) end
			if w.quake and s.last then later(0.44, function() Swing.crack(r.Position, r.CFrame.LookVector, true); knock(90, -1) end) end
		end
		if cur.id == "tsujikaze" and (s.last or cur.hot and s.step) then later(s.last and 0.5 or 0.24, function() Swing.wind(r.Position, r.CFrame.LookVector, s.last and 3 or 1, true); later(0.08, function() knock(50, 1); chaff(mid(), 0.7) end) end) end
		if cur.id == "yamaoroshi" and s.last and (cur.hot or cur.k == "slash") then later(0.62, function() Swing.gale(r.Position, true, cur.hot and 1 or 0.85); knock(80, 1); chaff(mid(), 1.6) end) end
		if cur.id == "mizukagami" and s.last and (cur.hot or cur.k == "slash") then
			local g = r.Position - Vector3.new(0, UP, 0)
			later(0.45, function() Swing.shadow(g + r.CFrame.RightVector * 6, cur.base.Position, C.arts.shadow[2], true); later(C.arts.shadow[2], function() knock(70, -1); chaff(mid(), 1.2) end) end)
		end
		if cur.id == "yakusoku" and a.k == "heavy" then later(0.30, function() Swing.crack(r.Position, r.CFrame.LookVector, true) end) end
	elseif a.k == "charge" then
		p:play("heavy", { from = 0.1, speed = 2.2, fade = 0.1, restart = true })
		Fx.sound("sheathe", r, 0.6); Fx.sound("rustle", r, 0.6)
		a.lv, cur.fx = 0, Shinken.tame(cur.id)
	elseif a.k == "wake" then
		cur.hot = true
		Cut.play("無双", C.musou.of[cur.id].name, y.hot, 0.45, y.brush)
		Swing.enter(r.Position, y, cur.id, Hud.flash)
	elseif a.k == "ougi" then
		cur.hot = true
		local v = (r.Position - cur.base.Position) * Vector3.new(1, 0, 1)
		cur.view = v.Unit
		cur.ou = { y = y, w = C.ougi.of[cur.id], p = p, key = KEY, yaw = math.atan2(v.X, v.Z), t = 0, i = 0, c = cur.base.Position + Vector3.new(0, UP, 0), mid = mid(),
			keep = function(q_: Vector3): Vector3 return q_ end,
			hurt = function(n: number, k: number) knock(26 * k, n % 2 == 0 and 1 or -1); chaff(mid(), 0.5) end,
			final = function() Hud.flash(Color3.new(1, 1, 1), 0.15); knock(60, 1); chaff(mid(), 2); cur.dummy.cut = 0 end, blade = cur.id }
	end
end
local function advance() cur.n += 1; local q = cur.list[cur.n]; if q then start(q) else cur.step, cur.list = nil, nil; cur.idle = 0 end end
local function tick(dt: number)
	local a, p, r, y = cur.step, cur.p, cur.r, Style[cur.id]
	for i = #cur.wait, 1, -1 do local w = cur.wait[i]; w[1] -= dt; if w[1] <= 0 then table.remove(cur.wait, i); w[2]() end end
	if not a then return end
	if a.k == "slash" or a.k == "heavy" then
		local s, n = a.s, a.name
		if p.freeze <= 0 then
			p.speed = rate(n) * Rules.pace(s, a.t) * (cur.drag > 0 and 0.3 or 1)
			a.t += dt * p.speed
		end
		cur.drag -= dt
		local rx, rz = Rules.root(Puppet.load("hero", n), a.t)
		local move = r.CFrame:VectorToWorldSpace(Vector3.new(rx - a.rx, 0, rz - a.rz) * M)
		a.rx, a.rz = rx, rz
		local from = s.from * 0.4
		if a.t > from and a.t < s.to and p.freeze <= 0 then move += r.CFrame.LookVector * a.go * M * dt * p.speed / (s.to - from) end
		local v = (r.Position + move - cur.base.Position) * Vector3.new(1, 0, 1)
		if v.Magnitude < 1.62 * M then v = v.Unit * 1.62 * M end -- 藁人形に埋まらない
		r.CFrame = CFrame.lookAt(cur.base.Position + v + Vector3.new(0, UP, 0), cur.base.Position + Vector3.new(0, UP, 0))
		local arc = Swing.arcOf(y, n)
		if arc and not a.arc and a.t >= arc[5] then a.arc = true; Swing.release(r, y, n, s, a.lv, cur.hot) end
		if a.k == "heavy" and not a.air and a.t > 0.93 then a.air = true; Fx.sound("swing_heavy", r, 1, 0.84) end
		if not a.hit and a.t >= s.from + (s.to - s.from) * 0.4 then
			a.hit = true
			local w = Swing.wayOf(y, n)
			local at = mid() + ((r.Position - mid()) * Vector3.new(1, 0, 1)).Unit * 0.12 * M
			local big, stop = Swing.bite(r, y, n, s, a.lv, cur.hot, at, false, function() return (p:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position end, Hud.flash)
			p.freeze, cur.drag = stop, stop + (big and 0.11 or 0.06)
			knock(big and 70 + a.lv * 14 or 42, w); chaff(at, big and 1.5 or 0.8)
			if s.step then -- 刀の技：重なる羽と、回る毒
				cur.pile = (cur.pile or -1) + 1
				if cur.id == "nureba" then Swing.pile(at, math.min(8, cur.pile), y) end
				if cur.id == "kyubi" then
					cur.fire = (cur.fire or 0) + (cur.hot and 2 or 1)
					if cur.fire >= 9 then cur.fire = 0; local c = p:at("Chest").Position; Swing.nine(CFrame.new(c) * r.CFrame.Rotation, c, at, true); later(0.5, function() knock(110, w); chaff(mid(), 2) end) end
				end
				if cur.id == "hatsuhi" or cur.id == "kaeribi" or cur.id == "yugane" or Shinken.list[cur.id] then cur.heat = math.min(C.arts.dawn[1], (cur.heat or 0) + (cur.hot and 2 or 1)) end
				if cur.id == "kumoi" then cur.heat = bit32.bor(cur.heat or 0, 2 ^ (s.step - 1)) end -- 猿・虎・蛇
				if BUD[cur.id] and n ~= "heavy" then for i = 1, cur.hot and 2 or 1 do
					cur.bud = (cur.bud or 0) + 1
					local key, l = KEY .. cur.bud, cur.hana
					if #l >= C.arts.tsubaki[1] then break end
					table.insert(l, key)
					Swing.plant(key, at + r.CFrame:VectorToWorldSpace(Vector3.new(math.random(-14, 14) / 10, math.random(-10, 14) / 10, 0.5)), cur.id)
					if cur.id == "hyoka" then later(C.arts.tsubaki[2], function() local j = table.find(l, key); if j then table.remove(l, j); Swing.scatter({ key }, false, true); knock(18, w) end end) end
				end end
				if cur.id == "hataori" then
					cur.weave = math.min(C.arts.weave[1], (cur.weave or 0) + (cur.hot and 2 or 1))
					Swing.thread(at, cur.weave, C.arts.weave[1])
				end
				if cur.id == "pc" then cur.bug = math.min(C.arts.bug[1], (cur.bug or 0) + (cur.hot and 2 or 1)) end
				if cur.id == "yonaki" and (cur.pile + 1) % (cur.hot and 4 or 8) == 0 then Swing.burst(at, true); later(0.12, function() knock(110, w); chaff(mid(), 2) end) end
			end
			if cur.id == "meigen" then -- 拍に合わせて斬るたび、音が重なる。溜め斬りで放つ
				if n == "heavy" or cur.hot and s.last then local k = cur.heat or 0; cur.heat = 0; if k > 0 then Meigen.hibiki(r.Position, r.CFrame.LookVector, k, true); later(0.16, function() knock(40 + k * 10, w); chaff(mid(), 3) end) end
				else cur.heat = math.min(C.arts.mei[1], (cur.heat or 0) + (cur.hot and 2 or 1)) end
			end
			if cur.id == "jusanya" then -- 十三まで数えると、月の輪が走る
				local k = (cur.heat or 0) + (n == "heavy" and C.arts.jusan[4] or cur.hot and 2 or 1)
				if k >= C.arts.jusan[1] then k = 0; Jusanya.wa(r.Position, r.CFrame.LookVector, true); later(0.10, function() knock(150, w); chaff(mid(), 3) end) end
				cur.heat = k
			end
			if (n == "heavy" or cur.hot and s.last) and (cur.heat or 0) > 0 and cur.id ~= "kumoi" and cur.id ~= "jusanya" and cur.id ~= "meigen" then local k = cur.heat; cur.heat = 0; (Shinken.list[cur.id] and function(...) Shinken.big(cur.id, ...) end or cur.id == "kaeribi" and Kaeri.meguri or cur.id == "yugane" and Yugane.geko or Swing.dawn)(r.Position, r.CFrame.LookVector, k, true); if cur.id == "yugane" then for i = 1, 2 do later(C.arts.geko[4] + i * C.arts.geko[5], function() knock(20 + k * 4, w) end) end end; later(cur.id == "kaeribi" and 0.30 or cur.id == "yugane" and C.arts.geko[4] or 0.14, function() knock(40 + k * 8, w); chaff(mid(), 2) end) end
			if cur.id == "kumoi" and (n == "heavy" or cur.hot and s.last) and (cur.heat or 0) > 0 then local k = cur.heat; cur.heat = 0; Sanju.go(r.Position, r.CFrame.LookVector, k, mid(), true); later(0.20, function() knock(70, w) end); if k == 7 then later(C.arts.sanju[4], function() knock(110, w); chaff(mid(), 3) end) end end
			if (n == "heavy" or cur.hot and s.last) and cur.hana and #cur.hana > 0 then local l = cur.hana; cur.hana = {}; Swing.scatter(l, true, true, cur.id ~= "hyoka" and mid() or nil, function() return p:at("Chest").Position end, cur.id); later(0.12, function() knock(40 + #l * 8, w); chaff(mid(), 2) end) end
			if (n == "heavy" or cur.hot and s.last) and (cur.weave or 0) > 0 then local k = cur.weave; cur.weave = 0; Swing.reel(at, k, true); later(0.16, function() knock(40 + k * 7, w); chaff(mid(), 2) end) end
			if (n == "heavy" or cur.hot and s.last) and (cur.bug or 0) > 0 then local k = cur.bug; cur.bug = 0; Glitch.crash(at, k, true); later(0.10, function() knock(40 + k * 7, w); chaff(mid(), 2) end) end
			if cur.hot and C.musou.of[cur.id].rain then later(0.24, function() Swing.rain(mid()); knock(24, -w) end) end
		end
		if a.t >= s.cancel + (cur.id == "meigen" and not cur.hot and (C.arts.mei[5] + C.arts.mei[6]) / 2 or 0) then
			local nx = cur.list[cur.n + 1]
			if nx and nx[1] ~= "rest" or p:done() then advance() elseif nx then p.speed = rate(n) * Rules.pace(s, a.t) end
		end
	elseif a.k == "charge" then
		a.t += dt
		if p.time > 0.6 then p.time, p.speed = 0.66 + 0.07 * math.sin(os.clock() * 2.4), 0 end -- 静かに息を整える
		local lv, hilt = Rules.level(C, a.t), p:at("HandR").Position
		cur.fx.set(r.Position, hilt, math.min(1, a.t / C.charge.at[3]), lv)
		if lv > a.lv then a.lv = lv; Swing.level(r, hilt, lv) end
		if a.t > C.charge.at[3] + 0.3 then advance() end
	elseif a.k == "wake" then
		a.t += dt
		if a.t > 0.8 then advance() end
	elseif a.k == "ougi" then
		a.t += dt
		if cur.ou then Swing.ougi(cur.ou, r, dt) end
		if a.t > cur.ou.w.free + 0.7 then advance() end
	elseif a.k == "rest" then
		a.t += dt
		if a.t > 0.25 then cur.hot = false end
		if p.name ~= y.guard and (p:done() or p.name == "sheathe" and a.t > 0.5) and not cur.dummy.cut then p:play(y.guard, { fade = 0.3 }) end
		if a.t > (cur.k == "ougi" and 1.5 or 1.0) then advance() end
	end
end

---------------------------------------------------------------- 開け閉め
local function face(id: string)
	local def = Forge.swords[id]
	name:set(def.name); line:set(def.line)
	state:set(cur.owned(id) and def.trait or (def.how and def.how .. "刀　／　" or "まだ打っていない刀　／　") .. def.trait)
end
local function mark(k: string) for n, q in tabs do local on = n == k; q.ink.ImageColor3 = on and WINE or INK; q.t:color(on and GOLD or PAPER) end end
-- 幕を一瞬おろして、次の見せ場へ
local function go(k: string)
	cur.dip, cur.next = 0, k
end
function Trial.show(k: string)
	if not cur or not LABEL[k] then return end
	Fx.sound("paper", nil, 0.35)
	cur.all = k == "all"
	cur.tab = k
	mark(k)
	go(k == "all" and "slash" or k)
end
function Trial.step(n: number)
	if not cur then return end
	local i = table.find(Forge.swordOrder, cur.id) or 1
	cur.id = Forge.swordOrder[(i - 1 + n) % #Forge.swordOrder + 1]
	face(cur.id)
	Trial.show(cur.tab)
end
function Trial.close()
	local c = cur
	if not c then return end
	reset()
	cur = nil
	c.p:destroy(); c.r:Destroy(); c.trail.part:Destroy(); c.folder:Destroy()
	for _, l in c.lights do l:Destroy() end
	Cut.edge(false, PAPER, 1, 1)
	Fx.shake, Fx.zoom, Fx.tilt = 0, 0, Vector3.zero
	gui.Enabled, black.Enabled, Hud.gui.Enabled = false, false, true
	Trial.on = false
	c.done(c.id)
end
-- owned: 持っている刀か, done: 閉じた時（最後に見ていた刀）, skin: 着せる衣（無ければ今の衣）, tab: 始めに見せる場面, suji: 太刀筋の色（無ければ、いま使っている色）
function Trial.open(id: string, owned: (string) -> boolean, done: (string) -> (), skin: string?, tab: string?, suji: string?)
	if cur or not Trial.stage then return end
	local base = Trial.stage()
	local q = build(base)
	local p = Puppet.new("hero", nil, skin or game:GetService("Players").LocalPlayer:GetAttribute("Skin"))
	local r = Fx.spot(base.Position)
	cur = { id = id, base = base, p = p, r = r, folder = q.folder, dummy = q.dummy, doll = q.doll, lights = q.lights, owned = owned, done = done, wait = {}, drag = 0, spin = 0, dark = 1, n = 0, tab = "all",
		trail = Fx.trail(1, PAPER, 0.16), idle = 0, dye = (require(Shared.Zeni) :: any).dye(suji or game:GetService("Players").LocalPlayer:GetAttribute("Suji") or ""), quick = (require(Shared.Outfit) :: any).hito(skin or game:GetService("Players").LocalPlayer:GetAttribute("Skin")).speed }
	local g = Instance.new("Highlight")
	g.FillTransparency, g.OutlineTransparency, g.DepthMode, g.Enabled, g.Parent = 0.78, 0.1, Enum.HighlightDepthMode.Occluded, false, p.model
	cur.glow = g
	Trial.on = true
	Hud.gui.Enabled, gui.Enabled, black.Enabled = false, true, true
	dip.BackgroundTransparency = 0
	reset()
	face(id)
	Trial.show(tab or "all")
	cur.dip = 0.18 -- はじめから暗い所で
end
function Trial.key(k: any)
	if k == Enum.KeyCode.C or k == Enum.KeyCode.X or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then Trial.close()
	elseif k == Enum.KeyCode.A or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then Trial.step(-1)
	elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then Trial.step(1)
	else
		local i = k.Value - Enum.KeyCode.One.Value + 1
		if ORDER[i] then Trial.show(ORDER[i]) end
	end
end
Run:BindToRenderStep("Trial", Enum.RenderPriority.Camera.Value + 6, function(dt)
	if not cur then return end
	dt = math.min(dt, 0.1)
	-- 幕：0.18 秒で閉じ、立て直してから開く
	if cur.dip then
		cur.dip += dt
		if cur.dip >= 0.2 and cur.next then
			reset()
			play(cur.next)
			cur.next = nil
			cur.look, cur.pos, cur.hold = nil, nil, 0.55
		end
		if cur.dip > 0.5 then cur.dip = nil end
	end
	local want = cur.dip and (cur.dip < 0.2 and cur.dip / 0.18 or 1 - (cur.dip - 0.2) / 0.3) or 0
	dip.BackgroundTransparency = 1 - math.clamp(want, 0, 1)
	-- 構えを見せる一呼吸ののち、始める
	if cur.hold then cur.hold -= dt; if cur.hold <= 0 then cur.hold = nil; advance() end
	elseif cur.list then tick(dt)
	else
		cur.idle += dt
		if cur.all and cur.idle > 0.1 and not cur.dip then -- 通し：次の見せ場へ。最後まで見せたら、構えて待つ
			local i = table.find(ORDER, cur.k) or 5
			if i < 5 then go(ORDER[i + 1]) else cur.all = false; mark("all") end
		end
	end
	local p, r, y = cur.p, cur.r, Style[cur.id]
	local feet = r.CFrame * CFrame.new(0, -UP, 0)
	if p.kami then p.kami.heat = cur.heat or 0 end; if p.shin then p.shin.heat = cur.heat or 0 end
	p:update(dt, feet)
	Spirit.update(KEY, cur.hot, cur.id, y, feet, dt, true, p:at("HandR").Position)
	Swing.lit(KEY, feet, p:at("Chest").Position, cur.id == "kyubi" and cur.fire or 0, dt)
	Sanju.follow(KEY, cur.id == "kumoi" and cur.heat or 0, p:at("Chest").Position, dt)
	Kaeri.follow(KEY, cur.id == "kaeribi" and cur.heat or 0, p:at("Chest").Position, dt)
	Yugane.follow(KEY, cur.id == "yugane" and cur.heat or 0, p:at("Chest").Position, dt)
	if cur.id == "meigen" then Meigen.follow(KEY, cur.heat or 0, p, dt) else Meigen.drop(KEY) end
	Jusanya.follow(KEY, cur.id == "jusanya" and cur.heat or 0, p, dt)
	if cur.glow.Enabled ~= cur.hot then cur.glow.Enabled = cur.hot; if cur.aura then cur.aura:Destroy(); cur.aura = nil end; if cur.hot then cur.aura = Fx.aura(r, y.hot, y.deep) end end
	cur.glow.FillColor, cur.glow.OutlineColor = y.deep, y.hot
	cur.trail.trail.Color, cur.trail.trail.Lifetime = cur.dye and ColorSequence.new(cur.dye.c, cur.dye.hot) or ColorSequence.new(cur.hot and y.hot or y.color, cur.hot and y.deep or y.color), y.life * (cur.hot and 1.6 or 1)
	local w = p:at("Weapon")
	local t0, t1 = w * Vector3.new(0, 0.207 * M, 0), w * Vector3.new(0, (Forge.swords[cur.id].len - 0.06) * M, 0)
	local sp = cur.tip and (t1 - cur.tip).Magnitude / M / math.max(dt, 0.004) or 0
	Fx.edge(cur.trail, t0, t1, cur.id ~= "pc" and sp > 8 and sp < 60 and S[p.name] ~= nil)
	cur.tip = t1
	dummyStep(cur.dummy, cur.doll, dt)
	Cut.edge(cur.hot and not (cur.step and cur.step.k == "wake"), y.hot, 1, dt)
	-- 視点：斜め後ろから。奥義はゆっくり回り込む
	cur.spin += dt
	local a = cur.step
	local ou = cur.ou ~= nil
	local b = cur.base
	local from, at, fov
	if ou then
		local t = cur.ou.t
		local h = b.Position + Vector3.new(0, 1.5 * M, 0)
		local turn, lift = Swing.turn(cur.ou.w, t, 0.6, 0.26)
		from, at, fov = h + CFrame.Angles(0, turn, 0) * cur.view * (t < cur.ou.w.at[#cur.ou.w.at] - 0.5 and 14.5 or 17) * (cur.ou.w.wide or 1) + Vector3.new(0, 1.2 - lift, 0), h + Vector3.new(0, lift * 2.6 - 1.6, 0), 60
	else
		local s = 0.75 + 0.10 * math.sin(cur.spin * 0.35)
		local back = cur.hot and 4.7 or 4.0
		from, at, fov = b * (Vector3.new(math.sin(s) * back, 1.75, 1.35 + math.cos(s) * back) * M), b * (Vector3.new(-0.1, 1.02, 1.0) * M), cur.hot and 60 or 54
		if a and a.k == "charge" then fov -= 9 * math.min(1, a.t / C.charge.at[3]) end
	end
	if ou then from, at = Kamigami.view(from, at, b.Position.Y - 2) end
	cur.pos = cur.pos and (cur.pos :: Vector3):Lerp(from, 1 - math.exp(-dt * 7)) or from
	cur.look = cur.look and (cur.look :: Vector3):Lerp(at, 1 - math.exp(-dt * 7)) or at
	cur.fov = cur.fov and cur.fov + (fov - cur.fov) * math.min(1, dt * 5) or fov
	Fx.shake = math.max(0, Fx.shake - dt * 3.2)
	local s, t = Fx.shake * Fx.shake, os.clock() * 31
	Fx.tilt *= math.exp(-dt * 8)
	cur.lean = (cur.lean or Vector3.zero):Lerp(Fx.tilt, 1 - math.exp(-dt * 30))
	Fx.zoom *= math.exp(-dt * 9)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = cur.fov - Fx.zoom
	cam.CFrame = CFrame.lookAt(cur.pos, cur.look) * CFrame.Angles(math.noise(t, 1) * 0.055 * s + math.rad(cur.lean.X), math.noise(t, 2) * 0.055 * s + math.rad(cur.lean.Y), math.noise(t, 3) * 0.04 * s + math.rad(cur.lean.Z))
end)
function Trial.now(): any return cur end -- 検査用
return Trial
