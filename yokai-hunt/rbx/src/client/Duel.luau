--!strict
-- 一騎打ち（画面の言葉は「手合わせ」。字の絵に「騎」「勝」が無い）：里の中の試合場だけで動く、戦いの操作・相手の姿・画面。
-- 斬る・溜め・見切・避だけを使い、奥義と無双は無い。影との稽古は、この画面だけで進む
local RS, Players, Http = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local Dan = require(Shared.Dan) :: any
local C, Rules, Forge, Outfit, Shiai = require(Shared.Config) :: any, require(Shared.Rules), require(Shared.Forge) :: any, require(Shared.Outfit) :: any, require(Shared.Shiai) :: any
local M = C.M
local S: { [string]: any } = C.slash
local me = Players.LocalPlayer
local XZ = Vector3.new(1, 0, 1)
return function(o: any): any
	local D: any = { on = false }
	if not C.duel then
		function D.step(_: number, _: any, _: boolean) end
		function D.body(_: Player, _: any, _: BasePart, _: number): boolean return false end
		return D
	end
	local Hud, Fx, Act, FxR, State, actors, root, Puppet = o.Hud, o.Fx, o.Act, o.FxR, o.State, o.actors, o.root, o.Puppet
	local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
	local Swing, Style, Dash, Ink, Spirit = part("Swing"), part("Styles"), part("Dash"), part("Ink"), part("Spirit")
	local Grand = part("Grand")
	local O = Shiai.ougi
	local make, px, pic = Hud.make, Hud.px, Hud.pic
	local now = function(): number return workspace:GetServerTimeNow() end
	local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end
	local mid = at(Shiai.at[1], Shiai.at[2], 0)
	local SPEED = { draw = 1.9, sheathe = 2.2, parry = 1.1, dodge = 1, charge = 2.2, hurt = 1, down = 1 } :: { [string]: number }
	local FROM = { charge = 0.1 } :: { [string]: number }
	local FREE = { charge = 99, draw = 0.95, sheathe = 2.35, parry = 0.62, dodge = 0.42, hurt = 0.55, down = 99 } :: { [string]: number }
	local BLADE0 = 0.207
	local d: any = nil -- いまの試合（サーバーから）
	local kage: any = nil -- 影
	local T: any = nil -- 奥義の構え { a, v, t }。a: 打つ人（影は "kage"）, v: 受ける人
	local G: any = nil -- 奥義の最中 { a, v, q, r, t }
	local st: any = { mode = "free", name = "", t = 0, parryT = -9, dodgeT = -9, safe = 0, kick = Vector3.zero, rx = 0, rz = 0, dir = Vector3.zero, lv = 0, ct = 0 }
	local function clipOf(p: Player, n: string): string return n == "dodge" and Style.of(p).guard or n == "charge" and "heavy" or n end
	local function first(): string return C.first[Forge.stats(me:GetAttribute("Blade"), 0, "").blade] end
	local function quick(p: Player): number return Forge.stats(p:GetAttribute("Blade"), 0, "").speed * Outfit.hito(p:GetAttribute("Skin")).speed end
	local function rate(p: Player, n: string): number return S[n] and S[n].speed * quick(p) or SPEED[n] or 1 end
	local function edge(p: Player): number return Forge.stats(p:GetAttribute("Blade"), 0, "").len - 0.06 end
	local function mine(): number return d and (d.who[1] == me.UserId and 1 or d.who[2] == me.UserId and 2) or 0 end
	local function rival(): Player? local i = mine(); return i > 0 and Ink.who(d.who[3 - i]) or nil end
	-- 向き合う相手：体（人形）と足元
	local function foe(): (any, CFrame?)
		if kage then return kage.p, kage.cf end
		local p = rival()
		local a = p and actors[p]
		if a and a.root and a.root.Parent then return a.p, a.root.CFrame end
		return nil, nil
	end
	local function live(): boolean if G or T and T.a == me then return false end; if kage then return kage.ph == "fight" end; return d ~= nil and d.ph == "fight" end

	---------------------------------------------------------------- 画面
	local W = Hud.touch and 400 or 560
	local gui = make("Frame", { Name = "Duel", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(Hud.touch and 0.54 or 0.5, 0, 0, px(Hud.touch and 8 or 18)), Size = UDim2.fromOffset(px(W), px(60)), BackgroundTransparency = 1 }, gui)
	local side: { any } = {}
	local function call(p: Player?): string -- 名と、今月の段
		local n = p and Dan.of(p:GetAttribute("Dan") or 0) or 0
		return p and p.DisplayName .. (n > 0 and "　" .. Dan.name(n) or "") or ""
	end
	local BW = (W - 70) / 2
	for i = 1, 2 do
		local right = i == 2
		local f = make("Frame", { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.new(right and 1 or 0, 0, 0, px(22)), Size = UDim2.fromOffset(px(BW), px(12)), BackgroundTransparency = 1 }, box)
		pic("bar", { Size = UDim2.new(1, px(10), 1, px(6)), Position = UDim2.fromOffset(-px(5), -px(3)), ImageColor3 = Color3.fromRGB(12, 11, 13), ImageTransparency = 0.2, ZIndex = 1 }, f)
		local function clip(c: Color3, z: number): any -- 真ん中へ向かって減る
			local q = make("Frame", { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.fromScale(right and 1 or 0, 0), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z }, f)
			pic("bar", { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.fromScale(right and 1 or 0, 0), Size = UDim2.fromOffset(px(BW), px(12)), ImageColor3 = c, ZIndex = z }, q)
			return q
		end
		local late, hp = clip(Color3.fromRGB(206, 188, 150), 2), clip(Color3.fromRGB(190, 52, 40), 3)
		local name = Ink.plain("", 15, { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.new(right and 1 or 0, 0, 0, 0), Size = UDim2.fromOffset(px(BW), px(20)), TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 }, box)
		local pips = {}
		for k = 1, Shiai.need do -- 取った本数
			pips[k] = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(right and 1 or 0, (right and -1 or 1) * px(8 + (k - 1) * 18), 0, px(52)), Size = UDim2.fromOffset(px(12), px(12)), ImageColor3 = Ink.INK, ZIndex = 4 }, box)
		end
		local kb = make("Frame", { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.new(right and 1 or 0, 0, 0, px(37)), Size = UDim2.fromOffset(px(BW), px(4)), BackgroundTransparency = 1 }, box) -- 奥義の気
		pic("thin", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(12, 11, 13), ImageTransparency = 0.35, ZIndex = 1 }, kb)
		local ki = pic("thin", { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.fromScale(right and 1 or 0, 0), Size = UDim2.fromScale(0, 1), ImageColor3 = Ink.GOLD, ZIndex = 2 }, kb)
		side[i] = { ki = ki, hp = hp, late = late, name = name, pips = pips, v = 1, w = 1 }
	end
	local clock = Ink.text({ ruby = false, size = 26, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(12)), z = 4 }, box)
	local quit: any
	local asked = -9
	local tip = 0
	local function say(s: string, sec: number) tip += 1; local n = tip; Hud.tip(s); task.delay(sec, function() if tip == n then Hud.tip("") end end) end
	local QX, QY = 92, 34
	local corner = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(10), 0, px(10)), Size = UDim2.fromOffset(px(QX), px(QY)), BackgroundTransparency = 1 }, gui)
	quit = Ink.button("やめる", 0, 0, QX, QY, corner, function() D.quit() end, nil, 14)
	function D.quit()
		if os.clock() - asked > 2.5 and not kage then asked = os.clock(); say("もう一度押すと、やめる", 2.5) return end
		if kage then D.shade(false) end
		Act:FireServer("duel", "leave")
	end
	local full = false
	local function paint(names: { string }, hp: { number }, w: { number }, left: number?, ki: { number })
		for i, q in side do
			q.name.Text = names[i]
			q.v = hp[i] / Shiai.hp
			q.hp.Size = UDim2.fromScale(q.v, 1)
			q.ki.Size = UDim2.fromScale(math.clamp(ki[i] / 100, 0, 1), 1)
			q.ki.ImageColor3 = ki[i] >= 100 and Ink.GOLD:Lerp(Color3.new(1, 1, 1), 0.4 + 0.4 * math.sin(os.clock() * 7)) or Ink.GOLD
			for k, e in q.pips do e.ImageColor3, e.ImageTransparency = k <= w[i] and Ink.GOLD or Color3.fromRGB(96, 90, 82), k <= w[i] and 0 or 0.35 end
		end
		clock:set(left and tostring(math.clamp(math.ceil(left), 0, Shiai.sec)) or "")
		if not D.on then return end
		Hud.gauge(ki[1] / 100, ki[1] >= 100 and "ready" or "fill")
		if (ki[1] >= 100) ~= full then full = not full; if full then say(Hud.touch and "奥義を放てる" or "E　奥義を放てる", 3) end end
	end

	---------------------------------------------------------------- 自分の動き
	local function begin(name: string, from: number?)
		local a = actors[me]
		local r = root()
		if not a or not r or G or T and T.a == me then return end
		if st.fx and name ~= "charge" then st.fx.stop(); st.fx = nil; Hud.charge(nil) end
		local s = S[name]
		st.n = (st.n or 0) + 1
		st.mode, st.name, st.t, st.done, st.arc, st.swung, st.prev = "act", name, from or FROM[name] or 0, false, false, false, nil
		st.rx, st.rz = Rules.root(Puppet.load("hero", clipOf(me, name)), st.t)
		if name ~= "heavy" then st.lv = 0 end
		a.p:play(clipOf(me, name), { fade = name == "parry" and 0.04 or name == "hurt" and 0.05 or 0.1, speed = rate(me, name), from = st.t, restart = true })
		if s or Shiai.move[name] then Act:FireServer("duel", "act", name, name == "heavy" and st.lv or name == "parry" and Hud.touch or nil) end
		if s and name ~= "heavy" then Fx.sound("rustle", r, 0.5)
		elseif name == "charge" then Fx.sound("sheathe", r, 0.6); st.ct, st.clv, st.fx = 0, 0, Fx.charge()
		elseif name == "heavy" then Fx.sound("sheathe", r, 0.4)
		elseif name == "draw" or name == "dodge" or name == "sheathe" then Fx.sound(name, r, 0.5) end
		if name == "dodge" then Fx.dust(r.Position - Vector3.new(0, 2.7, 0), 0.35); Spirit.slip(a.p.skin, r.Position - Vector3.new(0, 2.8, 0), -st.dir, a.p) end
		st.lunge = 0
		local _, cf = foe()
		if s and cf then
			local v = (cf.Position - r.Position) * XZ
			if v.Magnitude < 7 * M then
				st.face = Rules.yawTo(v.X, v.Z)
				st.lunge = math.clamp(v.Magnitude / M - 1.25, 0, 2.6 + (C.charge.step[st.lv] or 0))
			end
		end
	end
	local function can(name: string): boolean
		if st.mode == "down" then return false end
		if st.mode == "free" then return true end
		if st.name == "charge" then return name == "dodge" or name == "parry" end
		if name == "charge" then name = "heavy" end
		local s = S[st.name]
		if name == "dodge" then return st.name ~= "hurt" and st.name ~= "dodge" and (not s or st.t < s.from * 0.8 or st.t > s.to) or st.t > (FREE[st.name] or 9) * 0.9 end
		if name == "parry" then return s ~= nil or st.name == "draw" or st.name == "dodge" and st.t > 0.16 or st.name == "hurt" and st.t > 0.12 and not st.broke or st.t > (FREE[st.name] or 9) * 0.5 end
		if S[name] then return s ~= nil and st.t >= s.cancel or not s and st.t > (FREE[st.name] or 9) * 0.92 end
		return false
	end
	local function try(name: string)
		if not live() then return end
		if name == "attack" then
			local s = st.mode == "act" and S[st.name]
			local n = s and s.next or first()
			if st.name == "charge" then return end
			if can(n) then begin(n) return end
		elseif name == "charge" then
			if st.name == "charge" then return end
			if can("charge") then begin("charge") return end
		elseif name == "dodge" and Dash.out then return
		elseif can(name) then
			if name == "parry" then
				st.wide = os.clock() - st.parryT < Shiai.again and not st.good and Shiai.thin or Hud.touch and Shiai.touch or Shiai.pc
				st.parryT, st.good = os.clock(), false
			elseif name == "dodge" then
				Dash.spend()
				st.slip = os.clock() - st.dodgeT < 0.9 and Shiai.slip or Shiai.dodge
				st.dodgeT = os.clock()
				local r, h = root()
				local v = h and h.MoveDirection or Vector3.zero
				st.dir = v.Magnitude > 0.1 and v.Unit or r and -r.CFrame.LookVector or Vector3.zAxis
			end
			begin(name)
			return
		end
		st.buffer, st.bufferT = name, os.clock()
	end
	local lunge: (() -> ()) = nil :: any -- 奥義を打つ（下で決める）
	local function hold(key: string, on: boolean) if on then st.hold, st.hk, st.rel = os.clock(), key, false else st.hold, st.rel = nil, true end end
	local PRESS: { [string]: (boolean) -> () } = {
		attack = function(on) hold("attack", on); if on then try("attack") end end,
		heavy = function(on) hold("heavy", on); if on then try("charge") end end,
		parry = function(on) if on then try("parry") end end,
		dodge = function(on) if on then try("dodge") end end,
		musou = function(on) if on then lunge() end end,
		jump = function(_) end, look = function(_) end,
	}
	local KEYS: { [any]: string } = { [Enum.KeyCode.E] = "musou", [Enum.KeyCode.ButtonB] = "musou", [Enum.KeyCode.F] = "parry", [Enum.KeyCode.Space] = "dodge", [Enum.KeyCode.ButtonX] = "attack", [Enum.KeyCode.ButtonY] = "heavy", [Enum.KeyCode.ButtonL1] = "parry", [Enum.KeyCode.ButtonA] = "dodge" }
	local was: { [string]: any } = {}
	function D.key(i: any, on: boolean)
		if Hud.touch and i.UserInputType == Enum.UserInputType.Touch then return end
		if on and Hud.choosing() then return end
		local k = KEYS[i.KeyCode]
		if i.UserInputType == Enum.UserInputType.MouseButton1 then k = "attack" elseif i.UserInputType == Enum.UserInputType.MouseButton2 then k = "heavy" end
		if i.KeyCode == Enum.KeyCode.H and on then D.quit() return end
		if k then PRESS[k](on) end
	end
	local function enter()
		if D.on then return end
		D.on = true
		st.mode, st.name, st.buffer, st.hold, st.kick, st.safe = "free", "", nil, nil, Vector3.zero, 0
		Hud.menu(nil); Hud.look(nil); Hud.guide(nil)
		for k, f in PRESS do was[k] = Hud.press[k]; Hud.press[k] = f end
		Hud.duel(true); o.tabs(false)
		Dash.clear(); Dash.v, Dash.out = 1, false
		quit.t:set(Hud.touch and "やめる" or "H　やめる")
	end
	local function exit()
		if not D.on then return end
		D.on = false
		if st.fx then st.fx.stop(); st.fx = nil; Hud.charge(nil) end
		for k in PRESS do Hud.press[k] = was[k] or function() end end -- 指を離すのが後になっても、困らない
		Hud.duel(false); Hud.breath(1, false); o.tabs(true)
		st.mode, st.name, st.buffer = "free", "", nil
		local a = actors[me]
		if a then a.p.freeze, a.p.speed = 0, 1 end
		Hud.gauge(0, "fill")
	end
	-- 位置に着く。k: 1 は里の方、2 は奥
	local function stand(k: number)
		local r = root()
		if not r then return end
		local p = at(Shiai.at[1] + (k == 1 and 1 or -1) * Shiai.stand, Shiai.at[2], 0) + Vector3.new(0, 2.9, 0)
		r.CFrame = CFrame.lookAt(p, Vector3.new(mid.X, p.Y, mid.Z))
		r.AssemblyLinearVelocity = Vector3.zero
		st.kick, st.face = Vector3.zero, nil
	end
	local function knocked(from: Vector3, kind: string, dmg: number)
		local r = root()
		if not r then return end
		local v = (r.Position - from) * XZ
		st.kick = (v.Magnitude > 0.1 and v.Unit or -r.CFrame.LookVector) * (kind == "block" and 12 or kind == "parry" and 16 or dmg > 28 and 40 or 24)
		if kind == "block" then Fx.hit(0.5) return end
		st.buffer = nil
		st.broke = kind == "parry"
		begin("hurt")
		if kind ~= "parry" then Fx.sound("hurt", r, 0.9); Hud.flash(nil, 0.6); Fx.hit(dmg > 28 and 1.4 or 1) end
	end
	-- 太刀が触れた時の見た目。a: 斬った側の人形と体, b: 受けた側の胸
	local function clash(kind: string, pos: Vector3)
		if kind == "parry" then
			Fx.sound("parry", pos, 1); Fx.sparks(pos, 1.6)
			Fx.card(pos, "burst", 9, math.random(0, 360), Color3.fromRGB(255, 226, 170), 0.2, 1.5, 4, true); Fx.card(pos, "ring", 6, 0, Color3.fromRGB(255, 214, 140), 0.32, 2.6, 2, true)
		elseif kind == "block" then Fx.sparks(pos, 0.9); Fx.sound("block", pos, 0.8) end
	end
	local function bitten(p: Player, r: any, pup: any, name: string, lv: number, pos: Vector3)
		local _, stop = Swing.bite(r, Style.of(p), name, S[name], lv, false, pos, false, function() return (pup:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position end, p == me and Hud.flash or function() end)
		pup.freeze = stop * 0.7
	end
	-- 刀の技（追い討ち）。r: 使い手の体, d: 相手の胸。見た目は、狩りの時と同じ物を使う
	local artN = 0
	local BUD = { hyoka = true, yuibi = true, wadachi = true, yatsuka = true, muen = true, shirasawari = true, guren = true, mukaebi = true }
	local function art(r: BasePart, d: Vector3, blade: string, mine: boolean)
		local p = r.Position
		local v = (d - p) * XZ
		local f = v.Magnitude > 0.1 and v.Unit or r.CFrame.LookVector
		local foot = Vector3.new(0, 2.8, 0)
		local function late(sec: number, go: () -> ()) task.delay(math.max(0, Shiai.late2 - sec), go) end
		if blade == "tsujikaze" then late(0.2, function() Swing.wind(p, f, 3, mine) end)
		elseif blade == "yakusoku" then late(0.1, function() Swing.crack(p, f, mine) end)
		elseif blade == "honeshigure" then for i = 0, 2 do late(i * 0.08, function() Swing.rain(d) end) end
		elseif blade == "nureba" then late(0, function() Swing.pile(d, 8, Style.nureba) end)
		elseif blade == "yamaoroshi" then late(0.05, function() Swing.gale(p, mine, 0.7) end)
		elseif blade == "mizukagami" then Swing.shadow(p + r.CFrame.RightVector * 6 - foot, Vector3.new(d.X, p.Y, d.Z) - foot, Shiai.late2, mine)
		elseif blade == "yonaki" then late(0.12, function() Swing.burst(d, mine) end)
		elseif blade == "hataori" then for i = 1, 3 do Swing.thread(d, i, 3) end; late(0.16, function() Swing.reel(d, 5, mine) end)
		elseif blade == "kyubi" then Swing.nine(CFrame.new(p) * r.CFrame.Rotation, p, d, mine)
		elseif blade == "hatsuhi" then late(0.14, function() Swing.dawn(p, f, 6, mine) end)
		elseif blade == "kaeribi" then late(0.2, function() part("Kaeri").meguri(p, f, 6, mine) end)
		elseif blade == "yugane" then late(0.2, function() part("Yugane").geko(p, f, 6, mine) end)
		elseif part("Shinken").list[blade] then late(0.2, function() part("Shinken").big(blade, p, f, 6, mine) end)
		elseif blade == "meigen" then late(0.16, function() part("Meigen").hibiki(p, f, 6, mine) end)
		elseif blade == "jusanya" then late(0.1, function() part("Jusanya").wa(p, f, mine) end)
		elseif blade == "kumoi" then late(0.3, function() part("Sanju").go(p, f, 1 + artN % 2 * 2, d, mine) end)
		elseif blade == "pc" then late(0.05, function() part("Glitch").crash(d, 6, mine) end)
		elseif BUD[blade] then -- 残した跡が、相手へ牙をむく
			local keys = {}
			for i = 1, 3 do keys[i] = "duel" .. artN .. "_" .. i; Swing.plant(keys[i], d + Vector3.new(math.cos(i * 2.1) * 2.2, i * 0.7 - 1.4, math.sin(i * 2.1) * 2.2), blade) end
			if blade == "hyoka" then late(0.12, function() Swing.scatter(keys, true, mine) end) else late(0.24, function() Swing.scatter(keys, true, mine, d, function() return p end, blade) end) end
		end
		artN += 1
	end
	-- 自分の一太刀が、相手に触れた
	local function touch(r: BasePart, pup: any, pos: Vector3)
		st.done = true
		if kage then D.cut(pos) return end
		Act:FireServer("duel", "hit", st.name)
		local a = actors[me]
		local guard = pup.name == "parry" and pup.time < 0.75 or pup.sidestep
		if not guard then bitten(me, r, a.p, st.name, st.lv, pos); Hud.combo(st.name == "heavy" or S[st.name].last) end -- 見切られそうな時は、返事を待つ
		st.felt = not guard
	end
	local function gait(a: any, r: CFrame, v: Vector3, guard: string, dt: number): any -- 構えたままの足運び
		local sp = v.Magnitude / M
		a.legW, a.legT, a.legYaw = a.legW or 0, a.legT or 0, a.legYaw or 0
		a.p:play(guard, { fade = 0.22 })
		local on = sp > 0.25
		a.legW += ((on and 1 or 0) - a.legW) * math.min(1, dt * 11)
		if on then
			local l = r:VectorToObjectSpace(v)
			local y = math.atan2(-l.X, -l.Z)
			local back = math.abs(y) > 1.9
			if back then y = Rules.wrap(y + math.pi) end
			a.legYaw += Rules.wrap(math.clamp(y, -1.2, 1.2) - a.legYaw) * math.min(1, dt * 12)
			a.legN = (sp > 2.6 or a.legN == "run" and sp > 2.2) and "run" or "walk"
			a.legT = (a.legT + dt * a.p:pace(a.legN, sp) * (back and -1 or 1)) % Puppet.load(a.p.who, a.legN).len
		end
		return a.legW > 0.01 and { name = a.legN or "walk", time = a.legT, yaw = a.legYaw, w = a.legW } or nil
	end
	local function slip(r: CFrame, dir: Vector3, t: number): (any, CFrame?) -- 避け：構えたまま、低く一歩で跳ぶ
		local l = r:VectorToObjectSpace(dir)
		local y = math.atan2(-l.X, -l.Z)
		local back = math.abs(y) > 1.75
		if back then y = Rules.wrap(y + math.pi) end
		local u = math.clamp(t / C.player.dodgeSec, 0, 1)
		local k = math.sin(math.min(1, u * 1.1) * math.pi) ^ 0.6
		local axis = Vector3.yAxis:Cross(dir)
		return { name = "run", time = (back and 1 - u or u) * 0.32, yaw = math.clamp(y, -1.4, 1.4), w = math.min(1, t / 0.05) * math.clamp((0.42 - t) / 0.1, 0, 1) }, axis.Magnitude > 0.1 and CFrame.fromAxisAngle(axis.Unit, math.rad(17) * k) or nil
	end
	local function burst(r: any, p: Player, name: string, lv: number) Swing.release(r, Style.of(p), name, S[name], lv, false) end

	function D.control(r: BasePart, h: Humanoid, dt: number)
		local a = actors[me]
		if not a then return end
		local pup, cf = foe()
		local dir = h.MoveDirection
		local gap = cf and (cf.Position - r.Position) * XZ or Vector3.zero
		local dist = gap.Magnitude / M
		local aim: number? = cf and dist > 0.05 and Rules.yawTo(gap.X, gap.Z) or nil
		local face: number? = aim
		h.AutoRotate = false
		local run = Dash.step(dt, st.mode == "free" and dir.Magnitude > 0.1 and live())
		Hud.breath(Dash.v, Dash.out)
		h.WalkSpeed = 0
		if G and (G.a == me or G.v == me) or T and T.a == me then -- 奥義の間は、動けない
			st.kick, st.buffer = Vector3.zero, nil
			if st.fx then st.fx.stop(); st.fx = nil; Hud.charge(nil) end
			st.mode, st.name = "free", ""
			if T and aim then local _, cy = r.CFrame:ToOrientation(); r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cy + Rules.wrap(aim - cy) * math.min(1, dt * 16), 0) end
			return
		end
		if st.mode == "down" then face = nil
		elseif st.mode == "act" then
			if st.name == "charge" then
				st.ct += dt
				st.t = math.min(0.62, st.t + dt * SPEED.charge)
				a.p.time, a.p.speed = st.t, 0
				local lv = Rules.level(C, st.ct)
				local hilt = a.p:at("HandR").Position
				st.fx.set(r.Position, hilt, math.min(1, st.ct / C.charge.at[3]), lv)
				if lv > st.clv then st.clv = lv; Swing.level(r, hilt, lv) end
				Hud.charge(st.ct, C.charge.at, lv)
				h.WalkSpeed = 1.2 * M
				if st.rel or not live() then
					if lv >= 1 and live() then st.lv = lv; begin("heavy", C.charge.start)
					elseif st.hk == "attack" and live() then begin(st.cutoff or first(), 0.10)
					else begin("draw", 0.5) end
				end
			elseif a.p.freeze <= 0 then
				local s = S[st.name]
				a.p.speed = rate(me, st.name) * (s and Rules.pace(s, st.t) or 1)
				st.t += dt * a.p.speed
			end
			if st.name ~= "charge" and st.name ~= "dodge" then face = st.face or face end
			local rx, rz = Rules.root(Puppet.load("hero", clipOf(me, st.name)), st.t)
			local move = r.CFrame:VectorToWorldSpace(Vector3.new(rx - st.rx, 0, rz - st.rz) * M)
			st.rx, st.rz = rx, rz
			local s = S[st.name]
			if s and st.lunge > 0 and st.t > s.from * 0.4 and st.t < s.to and dist > 1.2 then move += r.CFrame.LookVector * st.lunge * M * dt * (a.p.freeze <= 0 and a.p.speed or 0) / (s.to - s.from * 0.4) end
			if st.name == "dodge" then
				local f = function(t: number): number local u = math.clamp(t / C.player.dodgeSec, 0, 1); return 1 - (1 - u) ^ 2 end
				move = st.dir * C.player.dodgeDist * 0.8 * M * (f(st.t) - f(st.t - dt))
			elseif st.name == "charge" then move = Vector3.zero end
			r.CFrame += Vector3.new(move.X, 0, move.Z)
			local arc = s and Swing.arcOf(Style.of(me), st.name)
			if arc and not st.arc and st.t >= arc[5] then st.arc = true; burst(r, me, st.name, st.name == "heavy" and st.lv or 0) end
			if st.name == "heavy" and st.t > 0.93 and not st.swung then st.swung = true; Fx.sound("swing_heavy", r, 0.75 + 0.1 * st.lv, 1.05 - 0.07 * st.lv); Fx.sound("draw", r, 0.5, 1.25) end
			local w = Swing.hilt(a.p)
			if s and pup and not st.done and st.t >= s.from and st.t <= s.to and live() then
				local long = edge(me) + (st.name == "heavy" and C.charge.reach[math.max(1, st.lv)] or 0)
				local p1, p2 = pup:at("Hips").Position, pup:at("Head").Position
				for k = 0, 3 do
					local q = st.prev and st.prev:Lerp(w, k / 3) or w
					local far, pos = Rules.segDist(q * Vector3.new(0, BLADE0 * M, 0), q * Vector3.new(0, long * M, 0), p1, p2)
					if far < 0.62 * M then touch(r, pup, pos); break end
				end
			end
			st.prev = w
			local free = s and s.free or FREE[st.name] or 0.6
			if s and st.t > s.free and dir.Magnitude < 0.1 and not st.buffer then free = Puppet.load("hero", clipOf(me, st.name)).len end
			if st.t >= free then st.mode, st.name, st.face, st.broke = "free", "", nil, false end
		elseif live() then h.WalkSpeed = (run and C.player.run or C.player.drawn) * M end
		if st.hold and st.hk == "attack" and st.name ~= "charge" and live() then -- 押し続けたら、溜める
			local s = st.mode == "act" and S[st.name]
			if os.clock() - st.hold > 0.11 and (s and st.name ~= "heavy" and st.t < s.from - 0.01 or os.clock() - st.hold > 0.2 and can("charge")) then st.buffer = nil; st.cutoff = s and st.t < s.from and st.name or first(); begin("charge") end
		end
		if st.buffer then
			local b = st.buffer
			if os.clock() - st.bufferT > 0.45 then st.buffer = nil elseif b == "attack" and (st.mode == "free" or can(first())) or b ~= "attack" and can(b) then st.buffer = nil; try(b) end
		end
		if st.kick.Magnitude > 0.5 then r.CFrame += st.kick * dt; st.kick *= math.exp(-dt * 6.5) end
		if face then
			local _, cy = r.CFrame:ToOrientation()
			r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cy + Rules.wrap(face - cy) * math.min(1, dt * 16), 0)
		end
		-- 相手の体に埋まらない・輪の外へ出ない
		if cf and dist < 0.95 and dist > 0.01 and st.name ~= "dodge" then r.CFrame -= gap.Unit * math.min((0.95 - dist) * M, dt * 24) end
		local q = (r.Position - mid) * XZ
		if q.Magnitude > (Shiai.ring - 0.35) * M then r.CFrame -= q.Unit * (q.Magnitude - (Shiai.ring - 0.35) * M) end
	end
	---------------------------------------------------------------- 奥義。構え（合図）→ 打つ。見た目は狩りの奥義を、二秒ほどに縮めて使う
	local function who(k: any): (any, CFrame?) -- 人形と、体の所
		if k == "kage" then if kage then return kage.p, kage.cf end return nil, nil end
		local a = actors[k]
		if a and a.root and a.root.Parent then return a.p, a.root.CFrame end
		return nil, nil
	end
	local function poseOf(k: any): boolean -- 奥義が体を動かしている間は true
		return G ~= nil and (G.a == k or G.v == k) or T ~= nil and T.a == k
	end
	local function pose(k: any, p: any, cf: CFrame, dt: number)
		if G and G.a == k then cf = G.r.CFrame
		elseif T and T.a == k then
			if p.name ~= "heavy" then p:play("heavy", { fade = 0.12, speed = 0, from = 0.62, restart = true }) end
			p.freeze = 0
		elseif p.name ~= "hurt" and p.name ~= Style.of(me).guard then p:play("hurt", { fade = 0.06, speed = 0.5, restart = true }) end
		p:update(dt, cf * CFrame.new(0, -2.8, 0), nil)
	end
	local function halt(landed: boolean?)
		T = nil
		local g = G
		if not g then return end
		G = nil
		g.q.off = true
		Grand.clear(g.q)
		local cf = g.r.CFrame
		g.r:Destroy()
		local r = root()
		if g.a == me and r and landed then r.CFrame = CFrame.new(cf.X, r.Position.Y, cf.Z) * cf.Rotation elseif g.a == "kage" and kage then kage.cf = CFrame.new(cf.X, mid.Y + 2.9, cf.Z) * cf.Rotation end
		for _, k in { g.a, g.v } do
			local p = who(k)
			if p then p.freeze = 0; p:play(Style.of(k == "kage" and me or k).guard, { fade = 0.2 }) end
			if k ~= "kage" and actors[k] then actors[k].free, actors[k].arcAt, actors[k].dash = 0, nil, -9 end
		end
		if kage then kage.n, kage.more, kage.think = nil, nil, 0.8 end
	end
	local function ready_(a: any, v: any) -- 構え：刀が光る。ここで避ければ外れる
		halt()
		local p, cf = who(a)
		if not p or not cf then return end
		T = { a = a, v = v, t = 0 }
		local y = Style.of(a == "kage" and me or a)
		p:play("heavy", { fade = 0.12, speed = 0, from = 0.62, restart = true })
		local tip = (p:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position
		Fx.sound("kin", cf.Position, 1, 0.8); Fx.sound("sho", cf.Position, 0.5, 1.4)
		Fx.card(tip, "glint", 16, -18, y.core, 0.5, 1.5, 3, true); Fx.card(cf.Position, "ring", 9, 0, y.hot, O.tame, 0.35, 2, true)
		Fx.ring(cf.Position - Vector3.new(0, 2.7, 0), 9, 0.5); Fx.motes(y.motes, cf.Position, Vector3.yAxis, 1.6)
		if v == me then say("奥義が来る。避けろ", 1.6); Hud.flash(y.hot, 0.8) end
	end
	local function strike(a: any, v: any) -- 届いた
		halt()
		local p, from = who(a)
		local _, to = who(v)
		if not p or not from or not to then return end
		local owner = a == "kage" and me or a
		local blade = Forge.of(owner).blade
		local w = C.ougi.of[blade]
		local k, l = O.sec / (w.at[#w.at] - (w.god or 0)), {}
		for i, t in w.at do l[i] = (i == #w.at and t - (w.god or 0) or t) * k end
		local gap = (from.Position - to.Position) * XZ + Vector3.new(0.01, 0, 0)
		local c = Vector3.new(to.X, from.Y, to.Z)
		local lim = (Shiai.ring - 0.35) * M
		local q: any = { y = Style.of(owner), w = { name = w.name, at = l }, p = p, key = a, yaw = math.atan2(gap.X, gap.Z), t = 0, i = 0, c = c, mid = c + Vector3.new(0, -2.8 + 1.1 * M, 0), blade = blade }
		function q.keep(x: Vector3, _: Vector3): Vector3 -- 輪の中に立つ
			local u = (x - mid) * XZ
			if u.Magnitude <= lim then return x end
			x = c - (x - c); u = (x - mid) * XZ
			return u.Magnitude <= lim and x or Vector3.new(mid.X, x.Y, mid.Z) + u.Unit * lim
		end
		function q.hurt(n: number)
			local e = who(v)
			if e and n % 2 == 1 then e:play("hurt", { fade = 0.04, speed = 0.9, restart = true }) end
			if a == me then Hud.combo() elseif v == me then Fx.hit(0.4) end
		end
		function q.final()
			Hud.title(w.name, "", 1.2)
			local e = who(v)
			if e then e:play("hurt", { fade = 0.04, speed = 0.6, restart = true }) end
			if a == me then Hud.flash(Color3.new(1, 1, 1), 0.15); Hud.combo(true) elseif v == me then Hud.flash(nil, 0.4); Fx.hit(1.4) end
		end
		local s = Fx.spot(from.Position)
		s.CFrame = from
		G = { a = a, v = v, q = q, r = s, t = 0 }
		p.freeze = 0
		Swing.enter(from.Position, q.y, blade)
	end
	local function missed(a: any, v: any)
		halt()
		local p, cf = who(a)
		if not p or not cf then return end
		Fx.sound("swing_heavy", cf.Position, 1, 0.8); Fx.dust(cf.Position - Vector3.new(0, 2.7, 0), 1)
		if a == me then begin("hurt"); st.broke = true; say("かわされた", 1.6)
		elseif a ~= "kage" then local x = actors[a]; x.arcAt, x.last, x.free = nil, "hurt", os.clock() + 0.55; p:play("hurt", { fade = 0.05, speed = 1, restart = true }) end
		if v == me then say("かわした", 1.6) end
	end
	lunge = function()
		if not live() or T or st.mode == "act" and (st.name == "hurt" or S[st.name] ~= nil and not can("attack") and st.t < S[st.name].cancel) or st.name == "dodge" and st.mode == "act" then return end
		local _, cf = foe()
		local r = root()
		if not cf or not r then return end
		local ki = kage and kage.ki[1] or d and d.ki and d.ki[mine()] or 0
		if ki < 100 then return end
		if ((cf.Position - r.Position) * XZ).Magnitude > O.reach * 0.9 * M then say("もう少し近づいて、奥義", 1.6) return end
		if kage then kage.ki[1] = 0; ready_(me, "kage") else Act:FireServer("duel", "act", "ougi") end
	end
	-- 体の動き。試合をしている人だけ、ここで動かす（返り値 true）
	function D.body(p: Player, a: any, q: BasePart, dt: number): boolean
		local v = p:GetAttribute("Duel")
		if v == nil and not (p == me and D.on) then a.legW = 0; a.stamp = p:GetAttribute("Clip"); a.kneel = nil return false end
		if poseOf(p) then a.stamp = p:GetAttribute("Clip"); a.prevP = q.Position; pose(p, a.p, q.CFrame, dt) return true end
		local legs, tilt = nil, nil
		local g = q.CFrame * CFrame.new(0, -2.8, 0)
		local flow = q.AssemblyLinearVelocity * XZ
		if p == me and D.on then
			if st.mode == "free" then legs = gait(a, q.CFrame, flow, Style.of(p).guard, dt)
			elseif st.name == "dodge" then legs, tilt = slip(q.CFrame, st.dir, st.t) end
		else
			local s = p:GetAttribute("Clip") :: string?
			if s and s ~= a.stamp then
				a.stamp = s
				local n, t = string.match(s, "([^|]+)|(.+)")
				if n then
					local sp = rate(p, n)
					local head = n == "heavy" and C.charge.start or FROM[n] or 0
					a.last, a.dash = n, n == "dodge" and os.clock() or -9
					a.arcAt = S[n] and Swing.arcOf(Style.of(p), n) or nil
					a.p:play(clipOf(p, n), { fade = 0.1, speed = sp, from = head + math.clamp(now() - (tonumber(t) or 0), 0, 0.25) * sp, restart = true })
					a.free = os.clock() + ((S[n] and S[n].free or FREE[n] or 1) - head) / sp
				end
			end
			if a.kneel then a.free = math.huge end
			if S[a.last] and a.p.name == a.last then a.p.speed = rate(p, a.last) * Rules.pace(S[a.last], a.p.time) end
			if a.arcAt and a.p.name == a.last and a.p.time >= a.arcAt[5] then a.arcAt = nil; burst(q, p, a.last, a.last == "heavy" and 1 or 0) end
			if a.last == "charge" and a.p.name == "heavy" and a.p.time > 0.6 then a.p.time, a.p.speed = 0.62, 0 end
			local move = a.prevP and (q.Position - a.prevP) * XZ or Vector3.zero
			a.p.sidestep = os.clock() - (a.dash or -9) < 0.42
			if a.p.sidestep and move.Magnitude > 0.02 then legs, tilt = slip(q.CFrame, move.Unit, os.clock() - a.dash)
			elseif os.clock() > (a.free or 0) then legs = gait(a, q.CFrame, flow, Style.of(p).guard, dt) end
			a.prevP = q.Position
		end
		a.p:update(dt, tilt and CFrame.new(g.Position) * tilt * g.Rotation or g, legs)
		return true
	end

	---------------------------------------------------------------- 影。自分と同じ姿・同じ刀。取るたびに、少し強くなる
	local skill = 1
	local function shadePlay(n: string, from: number?)
		local k = kage
		k.n, k.t, k.arc, k.done = n, from or FROM[n] or 0, false, false
		k.p:play(clipOf(me, n), { fade = 0.1, speed = rate(me, n) * (S[n] and k.slow or 1), from = k.t, restart = true })
		k.lunge = 0
		if S[n] then Fx.sound("rustle", k.spot, 0.5) end
	end
	local function round(ph: string) kage.ph, kage.at = ph, os.clock() end
	local function mark(k: number) -- 影との一本ごとの始まり
		kage.hp = { Shiai.hp, Shiai.hp }
		kage.cf = CFrame.lookAt(at(Shiai.at[1] - Shiai.stand, Shiai.at[2], 0) + Vector3.new(0, 2.9, 0), mid + Vector3.new(0, 2.9, 0))
		kage.r, kage.safe, kage.parryT, kage.dodgeT, kage.think = k, 0, -9, -9, 1
		round("ready")
		shadePlay("draw")
		st.mode, st.name = "free", ""
		stand(1); begin("draw")
		Hud.title(({ "一本目", "二本目", "三本目", "四本目", "五本目" })[k], "", 1.3)
	end
	function D.shade(on: boolean)
		if on and not kage then
			local p = Puppet.new("hero", nil, me:GetAttribute("Skin"))
			p:wield(me:GetAttribute("Blade") or "mumei"); p:deck((require(Shared.Omen) :: any).now(me), me.UserId)
			local g = Instance.new("Highlight")
			g.DepthMode, g.FillColor, g.FillTransparency, g.OutlineColor, g.OutlineTransparency = Enum.HighlightDepthMode.Occluded, Color3.fromRGB(10, 12, 20), 0.12, Color3.fromRGB(150, 176, 206), 0.25
			g.Parent = p.model
			kage = { p = p, cf = CFrame.new(mid), spot = Fx.spot(mid), kick = Vector3.zero, w = { 0, 0 }, ki = { 0, 0 }, skill = skill, slow = ({ 0.8, 0.9, 1 })[skill], ph = "ready", at = 0, v = Vector3.zero }
			enter()
			mark(1)
		elseif not on and kage then
			halt()
			local k = kage
			kage = nil
			Fx.motes("ash", k.cf.Position, Vector3.yAxis, 1.6)
			k.p:destroy(); k.spot:Destroy()
			exit()
		end
	end
	local function gain(v: number) for i = 1, 2 do kage.ki[i] = math.min(100, kage.ki[i] + v * O.give) end end
	local function lose(i: number) -- i の側が、一本取られた
		halt()
		kage.w[3 - i] += 1
		kage.win = 3 - i
		round("end")
		if i == 1 then st.mode, st.name = "down", "down"; actors[me].p:play("down", { fade = 0.1, restart = true }) else shadePlay("down") end
		Hud.title(i == 1 and "取られた" or "一本", "", 1.6)
	end
	local function follow(i: number, more: number) -- 締めの太刀のあと、刀の技が追う。i: 受ける側（1 自分、2 影）
		local k, r = kage, root()
		if more < 1 or not r then return end
		local n = k.r
		art(i == 2 and r or k.spot, i == 2 and k.p:at("Chest").Position or actors[me].p:at("Chest").Position, me:GetAttribute("Blade") or "mumei", i == 2)
		task.delay(Shiai.late2, function()
			local q = root()
			if kage ~= k or k.r ~= n or k.ph ~= "fight" or not q or G then return end
			local t = os.clock()
			if i == 2 and t - k.dodgeT < Shiai.dodge or i == 1 and t - st.dodgeT < (st.slip or 0) then return end
			local pos = i == 2 and k.p:at("Chest").Position or actors[me].p:at("Chest").Position
			k.hp[i] = math.max(0, k.hp[i] - more); gain(more)
			Fx.impact(pos, Vector3.yAxis, 0.8, Style.of(me).hot); Fx.sound("cut", pos, 0.6)
			if i == 1 then Fx.sound("hurt", q, 0.6); Hud.flash(nil, 0.35); Fx.hit(0.7) end
			if k.hp[i] <= 0 then lose(i) end
		end)
	end
	local function shadeDmg(name: string, lv: number): number return Shiai.dmg(Forge.stats(me:GetAttribute("Blade"), 0, "").blade, name, lv, Outfit.hito(me:GetAttribute("Skin")).hand, Forge.stats(me:GetAttribute("Blade"), 0, "").speed) end
	function D.cut(pos: Vector3) -- 自分の太刀が、影に触れた
		local k, r = kage, root()
		local a = actors[me]
		if not r then return end
		local t = os.clock()
		if t - k.dodgeT < Shiai.dodge or t < k.safe then return end
		if t - k.parryT < Shiai.pc then k.ki[2] = math.min(100, k.ki[2] + O.parry); clash("parry", pos); knocked(k.cf.Position, "parry", 0); k.think = 0.05 return end
		local dmg, more = Shiai.split(me:GetAttribute("Blade") or "mumei", st.name, shadeDmg(st.name, st.lv))
		k.hp[2] = math.max(0, k.hp[2] - dmg); gain(dmg)
		k.safe = t + Shiai.safe
		bitten(me, r, a.p, st.name, st.lv, pos); Hud.combo(st.name == "heavy" or S[st.name].last)
		k.kick = r.CFrame.LookVector * (dmg > 28 and 34 or 18)
		if k.hp[2] <= 0 then lose(2) else shadePlay("hurt"); k.think = 0.35 + 0.3 * math.random(); follow(2, more) end
	end
	local function struck(pos: Vector3) -- 影の太刀が、自分に触れた
		local k, r = kage, root()
		if not r then return end
		local t = os.clock()
		if t - st.dodgeT < (st.slip or 0) or t < st.safe then return end
		if t - st.parryT < (st.wide or 0) then k.ki[1] = math.min(100, k.ki[1] + O.parry); clash("parry", pos); Hud.flash(Color3.fromRGB(255, 240, 210), 0.75); Fx.hit(0.8); st.good = true; st.t = math.max(st.t, 0.42); k.kick = (k.cf.Position - r.Position) * XZ * 0.6; shadePlay("hurt"); k.think = 0.75 return end
		local dmg = shadeDmg(k.n, k.lv or 1)
		local block = t - st.parryT < Shiai.late and not (k.n == "heavy" and k.lv == 3)
		if block then dmg = math.max(1, math.floor(dmg * Shiai.block + 0.5)) end
		local more = 0
		if not block then dmg, more = Shiai.split(me:GetAttribute("Blade") or "mumei", k.n, dmg) end
		k.hp[1] = math.max(0, k.hp[1] - dmg); gain(dmg)
		st.safe = t + Shiai.safe
		if block then clash("block", pos); knocked(k.cf.Position, "block", dmg) else bitten(me, k.spot, k.p, k.n, k.lv or 0, pos) end
		if k.hp[1] <= 0 then lose(1) elseif not block then knocked(k.cf.Position, "hit", dmg); follow(1, more) end
	end
	local function shadow(dt: number)
		local k, r = kage, root()
		if not r then return end
		if G then -- 奥義の間は、時も止まる
			k.at += dt
			k.v, k.kick = Vector3.zero, Vector3.zero
			if G.t >= O.sec and not G.paid then G.paid = true; k.hp[G.a == me and 2 or 1] = math.max(0, k.hp[G.a == me and 2 or 1] - O.dmg) end
			pose("kage", k.p, k.cf, dt)
			if G.t >= O.sec + O.tail then
				local i = G.a == me and 2 or 1
				halt(true); st.safe, k.safe = os.clock() + Shiai.safe, os.clock() + Shiai.safe
				if k.hp[i] <= 0 then lose(i) end
			end
			return
		end
		if T then
			if T.a == me and not T.saw and T.t > O.tame - 0.25 then -- 影も、合図を見て避ける事がある
				T.saw = true
				if (not k.n or k.n == "charge") and math.random() < 0.12 + 0.13 * k.skill then k.dodgeT = os.clock(); k.dir = (k.cf.RightVector * (math.random() < 0.5 and 1 or -1) - k.cf.LookVector * 0.7).Unit; shadePlay("dodge") end
			end
			if T.t >= O.tame then
				local a, v = T.a, T.v
				local t, far_ = os.clock(), ((r.Position - k.cf.Position) * XZ).Magnitude / M
				if k.ph ~= "fight" then halt()
				elseif far_ > O.reach or v == me and t - st.dodgeT < (st.slip or 0) or v == "kage" and t - k.dodgeT < Shiai.dodge then missed(a, v); if a == "kage" then shadePlay("hurt"); k.think = O.miss end
				else strike(a, v); k.n, k.more = nil, nil return end
			elseif T.a == "kage" then
				local _, cy = k.cf:ToOrientation()
				local to = (r.Position - k.cf.Position) * XZ
				k.cf = CFrame.new(k.cf.Position) * CFrame.Angles(0, cy + Rules.wrap(Rules.yawTo(to.X, to.Z) - cy) * math.min(1, dt * 9), 0)
				k.spot.CFrame = k.cf
				pose("kage", k.p, k.cf, dt)
				return
			end
		end
		local u = os.clock() - k.at
		if k.ph == "ready" and u > Shiai.ready then round("fight"); Hud.title("いざ", "", 0.8)
		elseif k.ph == "fight" and u > Shiai.sec then
			if k.hp[1] == k.hp[2] then k.win = 0; round("end"); Hud.title("引き分け", "", 1.6) else lose(k.hp[1] < k.hp[2] and 1 or 2) end
		elseif k.ph == "end" and u > Shiai.rest then
			if k.w[1] >= Shiai.need or k.w[2] >= Shiai.need or k.r >= Shiai.round then
				local up = k.w[1] > k.w[2]
				round("over"); st.mode, st.name = "free", ""
				Hud.title(up and "お見事" or "そこまで", up and skill < 3 and "影が、少し強くなった" or "", 2.4)
				skill = math.clamp(skill + (up and 1 or k.w[1] < k.w[2] and -1 or 0), 1, 3)
			else mark(k.r + 1) end
		elseif k.ph == "over" and u > 2.8 then Act:FireServer("duel", "leave"); D.shade(false) return end
		local gap = (r.Position - k.cf.Position) * XZ
		local dist = gap.Magnitude / M
		local s = S[k.n]
		local want = Vector3.zero
		if k.n then
			if k.n == "charge" then
				k.ct += dt; k.t = math.min(0.62, k.t + dt * SPEED.charge); k.p.time, k.p.speed = k.t, 0
				if k.ct > k.full then k.lv = Rules.level(C, k.ct); if dist < 4.4 then shadePlay("heavy", C.charge.start); k.lunge = math.clamp(dist - 1.25, 0, 3) else shadePlay("draw", 0.5) end end
			else
				if k.p.freeze <= 0 then k.p.speed = rate(me, k.n) * (s and k.slow * Rules.pace(s, k.t) or 1); k.t += dt * k.p.speed end
				if s then
					if k.lunge > 0 and k.t > s.from * 0.4 and k.t < s.to and dist > 1.2 then want += k.cf.LookVector * k.lunge * k.p.speed / (s.to - s.from * 0.4) end
					local arc = Swing.arcOf(Style.of(me), k.n)
					if arc and not k.arc and k.t >= arc[5] then k.arc = true; burst(k.spot, me, k.n, k.n == "heavy" and k.lv or 0) end
					if not k.done and k.t >= s.from and k.t <= s.to and k.ph == "fight" then
						local w = Swing.hilt(k.p)
						local a = actors[me]
						local far, pos = Rules.segDist(w * Vector3.new(0, BLADE0 * M, 0), w * Vector3.new(0, edge(me) * M, 0), a.p:at("Hips").Position, a.p:at("Head").Position)
						if far < 0.62 * M then k.done = true; struck(pos) end
					end
				elseif k.n == "dodge" then want += k.dir * C.player.dodgeDist * 0.8 / C.player.dodgeSec * math.max(0, 1 - k.t / C.player.dodgeSec) * 1.6 end
				local fin = s and (k.more and s.cancel or s.free) or FREE[k.n] or 0.6
				if k.n ~= "down" and k.t >= fin then
					if s and k.more and k.more > 0 and k.ph == "fight" and dist < 3 then k.more -= 1; if k.more == 0 then k.more = nil end; shadePlay(s.next); k.lunge = math.clamp(dist - 1.25, 0, 2)
					else k.n, k.more = nil, nil end
				end
			end
		end
		if k.ph == "fight" and (not k.n or k.n == "charge") then
			-- 相手の太刀を見て、受けるか、避けるか
			local ms = S[st.name]
			if ms and st.mode == "act" and st.t < ms.from and st.t > ms.from * 0.35 and dist < 3.4 and k.saw ~= st.n then
				k.saw = st.n
				local c = math.random()
				if c < 0.10 + 0.13 * k.skill then k.parryT = os.clock(); shadePlay("parry")
				elseif c < 0.16 + 0.22 * k.skill then k.dodgeT = os.clock(); k.dir = (k.cf.RightVector * (math.random() < 0.5 and 1 or -1) - k.cf.LookVector * 0.7).Unit; shadePlay("dodge") end
			end
			k.think -= dt
			if not k.n and k.think <= 0 then
				k.think = 0.5 + (1.5 - 0.35 * k.skill) * math.random()
				if k.ki[2] >= 100 and dist < 4.2 and not T then k.ki[2] = 0; k.n, k.v = nil, Vector3.zero; ready_("kage", me) return
				elseif dist < 3.2 then k.more = math.random(0, k.skill); if k.more == 0 then k.more = nil end; shadePlay(first()); k.lunge = math.clamp(dist - 1.25, 0, 2.4)
				elseif math.random() < 0.3 then shadePlay("charge"); k.ct, k.full = 0, ({ 0.5, 0.95, 1.45 })[math.random(1, k.skill)] end
				k.side = math.random() < 0.5 and 1 or -1
			end
			if not k.n and dist > 0.01 then
				local f = gap.Unit
				want += (dist > 2.7 and f * 3.4 or dist < 1.7 and -f * 2.2 or Vector3.zero) + f:Cross(Vector3.yAxis) * (k.side or 1) * 1.1
			end
		end
		k.v = k.v:Lerp(want * M, math.min(1, dt * (k.n and 30 or 8)))
		local pos = k.cf.Position + k.v * dt + k.kick * dt
		k.kick *= math.exp(-dt * 6.5)
		local q = (pos - mid) * XZ
		if q.Magnitude > (Shiai.ring - 0.35) * M then pos -= q.Unit * (q.Magnitude - (Shiai.ring - 0.35) * M) end
		local _, cy = k.cf:ToOrientation()
		if dist > 0.05 and k.n ~= "down" and not (s and k.t > s.from * 0.7) then cy += Rules.wrap(Rules.yawTo(gap.X, gap.Z) - cy) * math.min(1, dt * 9) end
		k.cf = CFrame.new(pos.X, mid.Y + 2.9, pos.Z) * CFrame.Angles(0, cy, 0)
		k.spot.CFrame = k.cf
		local legs, tilt = nil, nil
		if not k.n then legs = gait(k, k.cf, k.v, Style.of(me).guard, dt) elseif k.n == "dodge" then legs, tilt = slip(k.cf, k.dir, k.t) end
		local g = k.cf * CFrame.new(0, -2.9, 0)
		k.p:update(dt, tilt and CFrame.new(g.Position) * tilt * g.Rotation or g, legs)
		if kage and math.random() < dt * 5 then Fx.motes("ash", k.cf.Position - Vector3.new(0, 1.5, 0), Vector3.yAxis, 0.25) end
	end

	---------------------------------------------------------------- 試合の流れ（サーバーから）
	local lastId = ""
	local function flow()
		local s = State:GetAttribute("Duel")
		d = typeof(s) == "string" and s ~= "" and Http:JSONDecode(s) or nil
		local i = mine()
		if i == 0 then if not kage then exit() end elseif not D.on then if kage then D.shade(false) end; enter() end
		local key = d and d.id .. ":" .. d.r .. ":" .. d.ph or ""
		if key == lastId then return end
		lastId = key
		if not kage then halt(true) end
		if not d then for _, a in actors do a.kneel = nil end return end
		local down = d.ph == "end" and d.win > 0 and 3 - d.win or 0 -- 取られた方が、膝をつく
		for k = 1, 2 do
			local p = Ink.who(d.who[k])
			local a = p and actors[p]
			if not a then continue end
			if k == down then
				if p == me then st.mode, st.name = "down", "down"; if st.fx then st.fx.stop(); st.fx = nil; Hud.charge(nil) end else a.kneel = true; a.last = "down" end
				a.arcAt = nil
				a.p:play("down", { fade = 0.1, speed = 1, restart = true })
			elseif d.ph ~= "end" then a.kneel = nil; a.free = 0; if p == me and st.mode == "down" then st.mode, st.name = "free", "" end end
		end
		if i == 0 then return end
		if d.ph == "ready" then
			st.mode, st.name, st.safe = "free", "", 0
			Dash.v, Dash.out = 1, false
			stand(i); begin("draw")
			Hud.title(({ "一本目", "二本目", "三本目", "四本目", "五本目" })[d.r], "", 1.3)
		elseif d.ph == "fight" then Hud.title("いざ", "", 0.8)
		elseif d.ph == "end" then Hud.title(d.win == 0 and "引き分け" or d.win == i and "一本" or "取られた", "", 1.6)
		elseif d.ph == "over" then Hud.title(d.win == i and "お見事" or d.win == 0 and "引き分け" or "そこまで", "", 2.4) end
	end
	State:GetAttributeChangedSignal("Duel"):Connect(flow)
	FxR.OnClientEvent:Connect(function(k: string, a: any, b: any, kind: any, dmg: any, name: any, lv: any)
		if k == "duel_ask" then
			if D.on and not kage or Hud.choosing() or Hud.reading() or me:GetAttribute("Going") or not o.ready() then Act:FireServer("duel", "no") return end
			Fx.sound("paper", nil, 0.7)
			local p = Ink.who(a)
			Hud.menu("手合わせの申し込み", "先に二本取る。力は、同じにそろう", { { "受ける", function() if kage then D.shade(false) end; Act:FireServer("duel", "yes") end }, { "断る", function() Act:FireServer("duel", "no") end } }, call(p))
		elseif k == "duel_kage" then D.shade(true)
		elseif k == "duel_out" then if kage then D.shade(false); say("ほかの二人が、手合わせを始めた", 4) end
		elseif k == "duel_won" then
			if typeof(b) ~= "table" and typeof(b) == "number" and b > 0 then Hud.got({ zeni = b }) end
			if kind == nil then say("同じ相手とは、今日はもう数えない", 5) elseif a == true then say("これまでに、" .. kind .. "回取った", 5) end
		elseif k == "duel_dan" then -- a: いまの点, b: 上がった段, kind: 銭
			if b > 0 then
				task.delay(2.2, function() Hud.title(Dan.name(b), "段が上がった", 2.2); Fx.sound("sho", nil, 0.5, 1.2); if kind > 0 then Hud.got({ zeni = kind }) end end)
			end
			local left = Dan.next(a)
			task.delay(b > 0 and 4.6 or 2.4, function() say("今月の段位　" .. Dan.name(Dan.of(a)) .. (left and "　次の段まで、あと" .. left .. "点" or ""), 5) end)
		elseif k == "duel_ougi" then
			local x, y = actors[a], actors[b]
			if not x or not y or not x.root or not y.root then return end
			local r = root()
			if a ~= me and b ~= me and (kage or not r or (r.Position - mid).Magnitude > 16 * M) then return end -- 遠い人には、写さない
			if kind == "aim" then ready_(a, b) elseif kind == "go" then strike(a, b) else missed(a, b) end
		elseif k == "duel_art" then
			local x, y = actors[a], actors[b]
			if x and y and x.root and y.root then art(x.root, y.p:at("Chest").Position, kind, a == me) end
		elseif k == "duel_hit" then
			local x, y = actors[a], actors[b]
			if not x or not y or not x.root or not y.root then return end
			local pos = y.p:at("Chest").Position
			if kind == "parry" then
				clash("parry", x.p:at("HandR").Position:Lerp(y.p:at("HandR").Position, 0.5))
				if b == me then Hud.flash(Color3.fromRGB(255, 240, 210), 0.75); Fx.hit(0.8); st.good = true; st.t = math.max(st.t, 0.42); y.p.freeze = 0.12 end
				if a == me then knocked(y.root.Position, "parry", 0) else x.arcAt, x.last, x.free = nil, "hurt", os.clock() + 0.55; x.p:play("hurt", { fade = 0.05, speed = 1, restart = true }) end
			elseif kind == "art" then
				Fx.impact(pos, Vector3.yAxis, 0.8, Style.of(a).hot); Fx.sound("cut", pos, 0.6)
				if b == me then st.kick = (y.root.Position - x.root.Position) * XZ * 0.8; Fx.sound("hurt", y.root, 0.6); Hud.flash(nil, 0.35); Fx.hit(0.7) end
			elseif kind == "block" then clash("block", pos); if b == me then knocked(x.root.Position, "block", dmg) end
			elseif kind == "hit" then
				if a ~= me or not st.felt then bitten(a, x.root, x.p, name, lv, pos) end
				if b == me then if d and d.ph == "fight" then knocked(x.root.Position, "hit", dmg) end
				elseif not y.kneel then y.arcAt, y.last, y.free = nil, "hurt", os.clock() + 0.5; y.p:play("hurt", { fade = 0.05, speed = 1, restart = true }) end
			end
		end
	end)

	---------------------------------------------------------------- 申し込む
	local pickN = 0
	local function ask()
		local r = root()
		if not r then return end
		local near = {}
		for _, p in Players:GetPlayers() do
			local q = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if q and not p:GetAttribute("Going") and ((q :: BasePart).Position - mid).Magnitude < Shiai.near * M then table.insert(near, { p, ((q :: BasePart).Position - r.Position).Magnitude }) end
		end
		table.sort(near, function(a, b) return a[2] < b[2] end)
		local shade = { "影と手合わせ", function() Act:FireServer("duel", "kage") end }
		local rule = { "決まりを読む", function() Hud.paper("手合わせの決まり", "先に二本取る。一本は一分。\n使うのは、斬・溜め・見切・避。無双は無い。\n気が満ちれば、奥義。避ければ外れる。\n力は、同じにそろう。鍛えや守りは、効かない。\n刀の技と速さは、そのまま残る。\n負けても、膝をつくだけ。何も失わない。\n同じ相手から取って数えるのは、一日に三回まで。") end }
		local stop = { "やめる", function() end }
		if #near == 0 then Hud.menu("手合わせ", "いまは、相手がいない。影となら、できる", { shade, rule, stop }) return end
		pickN = pickN % #near + 1
		local p = near[pickN][1] :: Player
		local list = { { "申し込む", function() pickN -= 1; Act:FireServer("duel", "ask", p.UserId) end }, shade, rule, stop }
		if #near > 1 then table.insert(list, 2, { "ほかの人を見る", ask }) end
		Hud.menu("手合わせ", "この人に、申し込む", list, call(p))
	end
	D.look = { Shiai.gate[1], Shiai.gate[2], "手合わせをする", function() pickN = 0; ask() end, 2.4, nil, "選ぶ", function() return not d end }

	---------------------------------------------------------------- 毎コマ
	local fire: { any } = {}
	for i, l in Shiai.lights do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows = Color3.fromRGB(255, 150, 70), l[4], l[5], false
		g.Parent = Fx.spot(at(l[1], l[2], l[3]))
		fire[i] = { g = g, v = l[5] }
	end
	local flag = Hud.flag(at(Shiai.gate[1], Shiai.gate[2], 2.2), "")
	flag.mark("teawase")
	local map = workspace:FindFirstChild("Map")
	local place = map and map:FindFirstChild("Shiai")
	-- hide: 映像や試し斬りの間は、場を写さない
	function D.step(dt: number, r: BasePart?, busy: boolean, hide: boolean)
		if place then local to = not hide and map or nil; if place.Parent ~= to then place.Parent = to end end
		for i, f in fire do f.g.Enabled = not hide; f.g.Brightness = f.v * (0.8 + 0.35 * math.noise(os.clock() * 4.5, i * 7)) end
		if T then T.t += dt; if not kage and T.t > O.tame + 1.5 then halt() end end
		if G then
			G.t += dt
			Swing.ougi(G.q, G.r, dt)
			if not kage and G.t >= O.sec + O.tail then halt(true) end
		end
		if kage then shadow(dt) end
		local far = r and ((r.Position - mid) * XZ).Magnitude / M or 99
		-- 通りにいる間は路地の入り口に、抜けたら場の前に、札を立てる
		local sx, sy = r and -(r :: BasePart).Position.X / M or 0, r and (r :: BasePart).Position.Z / M or 0
		local out = sx > -8
		flag.part.Position = out and at(Shiai.mouth[1], Shiai.mouth[2], 2.4) or at(Shiai.gate[1], Shiai.gate[2], 2.2)
		local seen = out and math.sqrt((sx - Shiai.mouth[1]) ^ 2 + (sy - Shiai.mouth[2]) ^ 2) < 11 or not out and far < 26 and far > 3
		flag.set(not busy and not D.on and seen and (d and "手合わせをしている" or out and "奥　手合わせの場" or "手合わせの場") or nil)
		local watch = d ~= nil and (D.on or far < 16 and not busy)
		gui.Visible = (watch or kage ~= nil) and not hide
		corner.Visible = D.on and not (d and d.ph == "over")
		if kage then
			paint({ me.DisplayName, "影" }, kage.hp, kage.w, kage.ph == "fight" and Shiai.sec - (os.clock() - kage.at) or kage.ph == "ready" and Shiai.sec or nil, kage.ki)
		elseif watch then
			local i = mine() == 2 and 2 or 1 -- 自分は、いつも左
			local a, b = Ink.who(d.who[i]), Ink.who(d.who[3 - i])
			paint({ call(a), call(b) }, { d.hp[i], d.hp[3 - i] }, { d.w[i], d.w[3 - i] }, d.ph == "fight" and Shiai.sec - (now() - d.at) or d.ph == "ready" and Shiai.sec or nil, { d.ki[i], d.ki[3 - i] })
		end
		for _, q in side do if q.w > q.v then q.w = math.max(q.v, q.w - dt * 0.35) else q.w = q.v end; q.late.Size = UDim2.fromScale(q.w, 1) end
	end
	-- 視点：相手の胸へ向ける
	function D.aim(): Vector3?
		if not D.on then return nil end
		local _, cf = foe()
		return cf and cf.Position + Vector3.new(0, 0.6, 0) or nil
	end
	-- 手応えの揺れ。視点を決めた後に呼ぶ
	function D.shake(cam: Camera, dt: number)
		Fx.shake = math.max(0, Fx.shake - dt * 3.2)
		local s, t = Fx.shake * Fx.shake, os.clock() * 31
		Fx.tilt *= math.exp(-dt * 8)
		cam.CFrame *= CFrame.Angles(math.noise(t, 1) * 0.055 * s, math.noise(t, 2) * 0.055 * s, math.noise(t, 3) * 0.04 * s) * CFrame.Angles(math.rad(Fx.tilt.X), math.rad(Fx.tilt.Y), math.rad(Fx.tilt.Z))
		Fx.zoom *= math.exp(-dt * 9)
		cam.FieldOfView = 66 - Fx.zoom
	end
	-- 見ている人は、試合の間、輪の外にいる
	function D.keep(x: number, y: number): (number, number)
		if not d or D.on then return x, y end
		local vx, vy = x - Shiai.at[1], y - Shiai.at[2]
		local n = math.sqrt(vx * vx + vy * vy)
		local lim = Shiai.ring + 0.6
		if n > lim or n < 0.01 then return x, y end
		return Shiai.at[1] + vx / n * lim, Shiai.at[2] + vy / n * lim
	end
	flow()
	return D
end
