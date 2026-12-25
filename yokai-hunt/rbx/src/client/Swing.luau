--!strict
-- 太刀・手応え・無双・奥義の見せ方。戦い（Main）と、鍛冶場の試し斬り（Trial）が同じ物を使う
-- r: 体の中心に置いた部品（音の出どころ・向き）, y: 刀の見せ方（Styles）
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Shared").Config)
local M = C.M
local Fx, Style, Spirit = require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Styles")) :: any, require(script.Parent:WaitForChild("Spirit")) :: any
local Grand = require(script.Parent:WaitForChild("Grand")) :: any
local Swing = {}
local VOICE = { shiranagashi = "katashiro", uemura = "gaki", honeshigure = "karakasa", tsujikaze = "kamaitachi" } :: { [string]: string }
function Swing.arcOf(y: any, n: string): any return y.arc[n] or n == "heavy" and y.heavy or nil end
function Swing.wayOf(y: any, n: string): number local a = Swing.arcOf(y, n); return a and a[4] and -1 or 1 end -- 刃の走る向き（右へなら +1）

-- 刃が風を割る。lv: 溜めの段, on: 無双の間
function Swing.release(r: any, y: any, name: string, s: any, lv: number, on: boolean)
	local arc, way, heavy = Swing.arcOf(y, name), Swing.wayOf(y, name), name == "heavy"
	if not heavy then -- 踏み込んだ足が地を打ち、刃が風を割る
		Fx.sound(y == Style.mumei and s.last and "swing_heavy" or y.swing[1], r, y.swing[2], y.swing[3] * (s.last and 0.93 or 1))
		Fx.dust(r.Position + r.CFrame.LookVector * 1.4 - Vector3.new(0, 2.7, 0), 0.3)
	end
	Fx.sound("stamp", r, (heavy and 0.9 or 0.55) * (y.stamp or 1))
	Fx.kick(s.last and 1.6 or heavy and 1.2 or 0.5, way * 0.7, way * (heavy and 2.2 or 1.3))
	local k = (on and 1.25 or 1) * (1 + math.max(0, lv - 1) * 0.28)
	Fx.slash(r.CFrame * CFrame.new(0, 0.5, 0.4), arc[1], arc[2] * k, arc[3] * (on and 1.2 or 1), on and y.hot or lv > 1 and y == Style.mumei and Fx.heat[lv] or y.color, heavy and 0.30 + lv * 0.05 or y.life + 0.05, arc[4], y.ink, y.core)
	Fx.motes(y.motes, r.Position + r.CFrame.LookVector * 4 + Vector3.new(0, 0.6, 0), r.CFrame.RightVector * way + r.CFrame.LookVector, (s.last or lv > 1) and 1.3 or 0.6)
	if on and s.last then Fx.slash(r.CFrame * CFrame.new(0, 0.7, -1.2), -arc[1] * 0.6, arc[2] * 1.45, arc[3] * 0.6, y.hot, 0.36, not arc[4], y.ink, y.core); Fx.card(r.Position + r.CFrame.LookVector * 3, "splat", 9, math.random(0, 360), y.deep, 0.4, 1.6, 1) end
	if y.quake and s.last then Fx.rocks(r.Position + r.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0), 4, 0.6); Fx.dust(r.Position + r.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0), 1.2); Fx.sound("slam", r, 0.45, 1.1); Fx.hit(0.7) end
	if lv == 3 then Fx.slash(r.CFrame * CFrame.new(0, 0.9, -1), 26, 12, 1.4, y.hot, 0.5, false, y.ink, y.core); Fx.card(r.Position + r.CFrame.LookVector * 2, "ring", 9, 0, Fx.heat[3], 0.35, 2.6, 1.6) end
	if heavy then Fx.leaves(r.Position - Vector3.new(0, 2.2, 0), r.CFrame.LookVector, 8 + 8 * lv); Fx.hit(0.25 + 0.2 * lv) end
	if heavy or s.last then Fx.dust(r.Position - Vector3.new(0, 2.6, 0), 0.5) end
end
-- 斬り込んだ時の手応え。段が高いほど、長く止まり、深く響く。返り値: 強いか, 止まる秒
function Swing.bite(r: any, y: any, name: string, s: any, lv: number, on: boolean, pos: Vector3, paper: boolean, tip: () -> Vector3, flash: (Color3, number) -> ()): (boolean, number)
	if name == "heavy" then lv = math.max(1, lv) else lv = 0 end
	local w = Swing.wayOf(y, name)
	local big = lv > 0 or s.last == true
	local k = big and 1.25 + lv * 0.22 or 0.85
	local hot = on and y.hot or lv > 1 and y == Style.mumei and Fx.heat[lv] or y.color
	local side = r.CFrame.RightVector * w
	Fx.impact(pos, side, k, hot)
	Fx.sound(paper and "cut_paper" or big and "cut_heavy" or "cut", pos, (big and 1 or 0.85) * math.min(1.1, y.cut[1]), (1 - lv * 0.06) * y.cut[2])
	Fx.motes(y.motes, pos, side, big and 1.6 or 0.9)
	if y.drain then Fx.drain(pos, tip, big and 7 or 4) end
	if paper and big then Fx.sound("cut_heavy", pos, 0.6) end
	local cut = side * (big and 6 + lv * 1.5 or 4) + Vector3.new(0, name == "heavy" and 0 or 2.6, 0)
	Fx.streak(pos - cut, pos + cut, big and 0.7 or 0.4, hot, big and 0.2 or 0.13)
	if lv >= 2 then Fx.sound("slam", pos, 0.35 + 0.2 * lv, 1.35); Fx.leaves(r.Position - Vector3.new(0, 2, 0), r.CFrame.LookVector, 14 * lv) end
	if lv == 3 then Fx.sound("final", pos, 0.6, 1.1); flash(Color3.fromRGB(255, 226, 196), 0.55); Fx.rocks(pos - Vector3.new(0, 2, 0), 5, 0.6) end
	Fx.hit(big and 1.1 + lv * 0.28 or 0.72)
	Fx.kick(big and -2.6 - lv * 0.9 or -1.3, -w * (big and 1.6 or 1.1), -w * (big and 3.2 or 2)) -- 刃が止まる向きへ、画面ごと持っていかれる
	Fx.haptic(big)
	return big, ({ [0] = big and 0.15 or 0.085, 0.17, 0.23, 0.33 })[lv] * (on and 0.6 or 1) * y.cut[1] ^ 2
end
-- 溜めの段が上がった
function Swing.level(r: any, hilt: Vector3, lv: number)
	Fx.sound("kin", r, 0.35 + 0.12 * lv, 0.8 + 0.2 * lv)
	Fx.card(hilt, "glint", 7 + 5 * lv, -12, Fx.heat[lv], 0.3, 1.3, 3, true)
	Fx.card(r.Position - Vector3.new(0, 0.6, 0), "ring", 7, 0, Fx.heat[lv], 0.3, 1.5 + 0.3 * lv, 1)
	Fx.hit(0.18 * lv)
	if lv == 3 then Fx.sound("musou", r, 0.4, 1.3); Fx.leaves(r.Position - Vector3.new(0, 2.4, 0), Vector3.yAxis, 16) end
end
-- 無双の目覚め。flash があれば自分の画面
function Swing.wake(p: Vector3, y: any, blade: string, flash: ((Color3, number) -> ())?)
	Fx.sound("draw", p, 0.6); Fx.sound("kin", p, 0.7, 0.8)
	Fx.motes(y.motes or "ember", p, Vector3.yAxis, 1.4)
	if blade == "yakusoku" then Fx.sound("roar", p, 1, 0.92) elseif VOICE[blade] then Fx.sound("v_" .. VOICE[blade], p, 1, 0.8) end
	task.delay(0.6, function() -- 溜めた気が、弾ける
		local g = p - Vector3.new(0, 2.6, 0)
		Fx.sound("musou", p, 1); Fx.sound(y.swing[1], p, 1, 0.8)
		Fx.card(p, "burst", 18, math.random(0, 360), y.hot, 0.4, 1.7, 4, true); Fx.card(p, "ring", 13, 0, y.hot, 0.5, 3, 2.4); Fx.card(p, "splat", 13, math.random(0, 360), Color3.fromRGB(6, 5, 7), 0.6, 1.8, 1)
		Fx.motes(y.motes or "ember", p, Vector3.yAxis, 3); Fx.leaves(g, Vector3.yAxis, 24); Fx.ring(g, 14, 0.35); Fx.rocks(g, 5, 0.6)
		for i = 0, 2 do Fx.slash(CFrame.new(p) * CFrame.Angles(0, i * 2.1, 0), i * 14, 10, 2.4, y.hot, 0.45, i == 1, y.ink, y.core) end
		if y.quake then for i = 0, 4 do Fx.fissure(g, CFrame.Angles(0, i * 1.257, 0).LookVector, 5 * M, 30 * M) end; Fx.sound("slam", p, 1, 0.8) end -- 地が、放射に割れる
		if flash then Fx.hit(1.7); flash(y.hot, 0.45) end
	end)
end
-- 刀の技：遅れて走る風の刃 / 前へ裂ける地面 / 遅れて降る骨の一太刀 / 妖怪の一撃
function Swing.wind(p: Vector3, f: Vector3, n: number, mine: boolean)
	local y = Style.tsujikaze
	for i = 0, n - 1 do task.delay(i * 0.05, function() Fx.slash(CFrame.lookAt(p + f * (4 + i * 4 + (n == 1 and 4 or 0)), p + f * 30), i * 24 - (n == 1 and 0 or 24), 7 + i, 1.4, y.color, 0.32, i % 2 == 0, y.ink, y.core) end) end
	Fx.leaves(p + f * 6, f, 16); Fx.sound("swing", p, 1, 1.35); if mine then Fx.hit(0.5) end
end
function Swing.crack(p: Vector3, f: Vector3, mine: boolean)
	Fx.fissure(p - Vector3.new(0, 2.7, 0), f, 8 * M, 26 * M); Fx.dust(p + f * 4 - Vector3.new(0, 2.6, 0), 1.4); Fx.rocks(p + f * 5 - Vector3.new(0, 2.6, 0), 6, 0.7); Fx.sound("crack", p, 1); if mine then Fx.hit(1.3) end
end
function Swing.rain(d: Vector3)
	local y = Style.honeshigure
	Fx.streak(d + Vector3.new(math.random(-3, 3), 26, math.random(-3, 3)), d, 0.8, y.hot, 0.2); Fx.motes("rain", d, Vector3.zero, 0.8); Fx.impact(d, Vector3.yAxis, 0.7, y.hot); Fx.sound("cut", d, 0.6, 0.9)
end
function Swing.hand(d: Vector3, y: any, chest: (() -> Vector3)?): boolean
	local big = y == Style.yakusoku
	Fx.impact(d, Vector3.xAxis, big and 1.6 or 0.9, y.hot); Fx.motes(y.motes, d, Vector3.yAxis, big and 1.4 or 0.8)
	if big then Fx.card(d, "burst", 13, math.random(0, 360), y.hot, 0.25, 1.7, 3, true); Fx.card(d, "splat", 9, math.random(0, 360), y.ink, 0.45, 1.6, 1)
	else Fx.slash(CFrame.new(d), math.random(-80, 80), 6, 1.6, y.hot, 0.24, math.random() < 0.5, y.ink, y.core) end
	Fx.sound(big and "cut_heavy" or "cut", d, big and 0.9 or 0.55, big and 0.75 or 1.1)
	if y.drain and chest then Fx.drain(d, chest, 4) end
	return big
end

-- 奥義：立ち回りは刀ごと（Styles の ougi）。傷はサーバーが同じ時刻に入れる
-- q: { y, w=技の数字, p=人形, key=妖怪の持ち主, yaw=始めの向き, t=0, i=0, mid=斬る所, c=相手の立つ所（体の中心の高さ）, keep(q, c)=立てる所へ直す, hurt(n, k), final(向き) }
function Swing.ougi(q: any, r: any, dt: number)
	local y, o, at, c, mid, p = q.y, q.y.ougi, q.w.at, q.c, q.mid, q.p
	local low = c - Vector3.new(0, 2.6, 0)
	q.t += dt
	if not q.scars then Grand.start(q) end
	local function stand(ang: number, d: number)
		local to = q.keep(c + Vector3.new(math.sin(ang), 0, math.cos(ang)) * d * M, c)
		if (to - c).Magnitude < 0.5 then to += Vector3.new(0, 0, -2) end
		if (to - r.Position).Magnitude > 1 then Fx.streak(r.Position, to, 1.1, y.hot, 0.22); Fx.motes(y.motes, r.Position, (to - r.Position).Unit, 0.8) end
		r.CFrame = CFrame.lookAt(to, c)
	end
	-- 刃が当たる瞬間 hot に、ちょうど at が来るように振る
	local function swing(m: any, lead: number, speed: number, fade: number) p:play(m[1], { from = math.max(0, m[2] - lead * speed), speed = speed, fade = fade, restart = true }) end
	local function tip(): Vector3 return (p:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position end
	local function hurt(n: number, k: number)
		if q.off then return end
		Fx.sound(k > 1.3 and "cut_heavy" or "cut", mid, 0.9, y.cut[2] * (1 + n * 0.02)); Fx.impact(mid, r.CFrame.RightVector, k, n % 2 == 0 and y.hot or y.color); Fx.motes(y.motes, mid, r.CFrame.LookVector, k); Fx.hit(0.7 * k)
		if y.drain then Fx.drain(mid, tip, 5) end
		Grand.scar(q, n)
		Fx.zoom = -2 - n * 0.4 -- 斬るたびに、少しずつ開いていく
		q.hurt(n, k)
	end
	local n = q.i + 1
	if n == #at then
		local left = at[n] - q.t
		if left < 0.78 and q.big and not q.rose then q.rose = true; Spirit.hide(q.key); q.big.rise(low, q.yaw, math.max(0.3, left)) end
		if left > 0 then Grand.hush(q, left, tip()) end
	end
	local lead = o.slow and 0.34 or 0.07
	if n < #at and q.t >= at[n] - lead then
		q.i = n
		local cf = CFrame.lookAt(mid, mid + r.CFrame.LookVector)
		if o.rain then -- 骨時雨：上段に構えたまま。骨の太刀が、空から降る
			if n == 1 then stand(q.yaw, o.near); p:play(o.clips[1][1], { fade = 0.12 }); Fx.sound("kin", r, 0.8, 0.7) end
			local d = Vector3.new(math.random(-20, 20) / 10, 0, math.random(-20, 20) / 10) * M * 0.8
			task.delay(0.02, function() Fx.streak(mid + d + Vector3.new(math.random(-4, 4), 34, math.random(-4, 4)), mid + d - Vector3.new(0, 4, 0), 1.3, n % 2 == 0 and y.hot or y.core, 0.26); Fx.dust(low + d, 0.5) end)
			Fx.sound(y.swing[1], mid, 0.5, 1.1 + n * 0.03)
			task.delay(lead, hurt, n, 1)
		elseif o.pass and n > o.pass then -- 辻風：刀を納めた後、斬った跡が一度に開く
			Fx.slash(cf, n * 71 % 180 - 90, 11, 2.0, n % 2 == 0 and y.hot or y.color, 0.4, n % 2 == 0, y.ink, y.core)
			task.delay(lead, hurt, n, 1.2)
		else
			stand(q.yaw + n * o.turn, o.near)
			local m = o.clips[(n - 1) % #o.clips + 1]
			swing(m, lead, o.speed, 0.04)
			Spirit.strike(q.key, n, false, m[1], o.speed)
			task.delay(math.max(0, lead - 0.07), function() Fx.slash(cf, n * 67 % 180 - 90, o.slow and 11 or 7.5, o.slow and 4.4 or 2.2, n % 2 == 0 and y.hot or y.color, o.slow and 0.4 or 0.26, n % 2 == 0, y.ink, y.core) end)
			Fx.sound(y.swing[1], r, 0.7, y.swing[3] * 1.1)
			task.delay(lead, function()
				hurt(n, o.slow and 1.8 or 1.1)
				if o.slow and not q.off then Fx.fissure(low, r.CFrame.LookVector, 6 * M, 30 * M); Fx.rocks(low, 7, 0.9); Fx.dust(low, 1.8); Fx.sound("slam", mid, 0.9); Fx.hit(1.4); p.freeze = 0.12 end
			end)
		end
	elseif n == #at and not q.swung and q.t >= at[n] - (o.pass and 0.95 or 0.58) then
		q.swung = true
		task.delay(o.pass and 0.6 or 0.2, function() Spirit.strike(q.key, n, true, o.last[1], o.last[3]) end)
		if o.pass then stand(q.yaw + math.pi, o.last[4]); r.CFrame = r.CFrame * CFrame.Angles(0, math.pi, 0); p:play("sheathe", { from = 0.95, speed = o.last[3], fade = 0.1, restart = true }) -- 背を向けて、静かに納める
			task.delay((o.last[2] - 0.95) / o.last[3], function() if q.off then return end; Fx.sound("kin", r, 1, 1.2); Fx.sound("sheathe", r, 0.9, 1.1); Fx.card(p:at("Saya").Position, "glint", 14, -12, y.core, 0.3, 1.3, 3, true) end)
		else stand(q.yaw, o.last[4]); swing(o.last, at[n] - q.t, o.last[3], 0.1); Fx.sound("sheathe", r, 0.8, 0.8) end
	elseif n == #at and q.t >= at[n] then
		q.i = n
		local cf = CFrame.lookAt(mid, mid + r.CFrame.LookVector)
		local main = Swing.arcOf(y, o.last[1]) or { 12 }
		Fx.slash(cf, main[1], 16, 6, y.color, 0.6, main[4], y.ink, y.core); Fx.slash(cf, 58, 12, 4, y.hot, 0.5, false, y.ink, y.core); Fx.slash(cf, -62, 12, 4, y.hot, 0.5, true, y.ink, y.core)
		local side = CFrame.Angles(0, 0, math.rad(main[1]))
		local dir = (cf.Rotation * side).RightVector * 34
		Fx.streak(mid - dir, mid + dir, 2.4, y.core, 0.5)
		Fx.impact(mid, r.CFrame.RightVector, 2.4, y.hot); Fx.sound("cut_heavy", mid, 1, y.cut[2]); Fx.sound("final", mid, 1); Fx.sound("break", mid, 0.6, 0.8); Fx.sound(y.swing[1], r, 1, 0.85)
		Fx.motes(y.motes or "ember", mid, Vector3.yAxis, 4); Fx.ink(mid, r.CFrame.LookVector, 2.6); Fx.dust(low, 2); Fx.rocks(low, 8, 0.9)
		Fx.papers(low, y == Style.shiranagashi and 60 or y == Style.mumei and 26 or 8)
		if y.quake then for i = -1, 1 do Fx.fissure(low, (r.CFrame * CFrame.Angles(0, i * 0.6, 0)).LookVector, 10 * M, 34 * M) end; Fx.sound("slam", mid, 1, 0.8); Fx.sound("crack", mid, 1) end
		if y.drain then Fx.drain(mid, function() return r.Position + Vector3.new(0, 1, 0) end, 18) end
		if o.rain then for i = 1, 10 do task.delay(i * 0.03, function() local d = Vector3.new(math.random(-12, 12), 0, math.random(-12, 12)); Fx.streak(mid + d + Vector3.new(0, 30, 0), mid + d - Vector3.new(0, 4, 0), 0.7, y.hot, 0.3) end) end end
		Fx.hit(1.7)
		Grand.boom(q, low, r.CFrame.LookVector)
		p.freeze = 0.26
		q.final(r.CFrame.LookVector)
	end
end
return Swing
