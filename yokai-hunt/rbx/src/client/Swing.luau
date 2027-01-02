--!strict
-- 太刀・手応え・無双・奥義の見せ方。戦い（Main）と、鍛冶場の試し斬り（Trial）が同じ物を使う
-- r: 体の中心に置いた部品（音の出どころ・向き）, y: 刀の見せ方（Styles）
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Shared").Config)
local M = C.M
local GOLD = Color3.fromRGB(255, 206, 116)
local Fx, Style, Spirit = require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Styles")) :: any, require(script.Parent:WaitForChild("Spirit")) :: any
local Grand = require(script.Parent:WaitForChild("Grand")) :: any
local Glitch = require(script.Parent:WaitForChild("Glitch")) :: any
local Toro = require(script.Parent:WaitForChild("Toro")) :: any
local Waza = require(script.Parent:WaitForChild("Waza")) :: any
local Abara, Shoji = require(script.Parent:WaitForChild("Abara")) :: any, require(script.Parent:WaitForChild("Shoji")) :: any
local Sanju = require(script.Parent:WaitForChild("Sanju")) :: any -- 雲居の、猿・虎・蛇
local Shinken = require(script.Parent:WaitForChild("Shinken")) :: any -- 伝説の四振り
local Swing = {}
-- 当たりを測る元。パソコンは刃ではなく、体の前へ真っすぐ届く
function Swing.hilt(p: any): CFrame return p.blade == "pc" and p.role and p.root * CFrame.new(0, 0.95 * M, 0.2 * M) * CFrame.Angles(-math.pi / 2, 0, 0) or p:at("Weapon") end
local VOICE = { shiranagashi = "katashiro", uemura = "gaki", honeshigure = "karakasa", tsujikaze = "kamaitachi", nureba = "karasu", yamaoroshi = "tengu", mizukagami = "gama", yonaki = "ushioni", hataori = "ningyo", yatsuka = "tsuchigumo", wadachi = "oboro", muen = "gashadokuro", kaeribi = "umibozu", jusanya = "dankazoe", meigen = "yopiano", kumoi = "nue", yugane = "tenko", shirasawari = "teshoji", hatsuhi = "shishi", hyoka = "honeonna" }
local Homura = require(script.Parent:WaitForChild("Homura")) :: any
local Hikitsune = require(script.Parent:WaitForChild("Hikitsune")) :: any
local Mukaebi = require(script.Parent:WaitForChild("Mukaebi")) :: any
local Fires = require(script.Parent:WaitForChild("Fires")) :: any
Swing.lit = Fires.step :: { [string]: string }
function Swing.arcOf(y: any, n: string): any return y.arc[n] or n == "heavy" and y.heavy or nil end
function Swing.wayOf(y: any, n: string): number local a = Swing.arcOf(y, n); return a and a[4] and -1 or 1 end -- 刃の走る向き（右へなら +1）

-- 太刀の光。突きは一直線、ほかは弧
function Swing.stroke(r: any, arc: any, k: number, w: number, color: Color3, sec: number, y: any, last: boolean?)
	if y.shin then Shinken.slash(r, y.shin, arc, k, sec + 0.06, last == true) return end
	if arc.thrust then Fx.thrust(r.Position + r.CFrame.LookVector * 1.6 + Vector3.new(0, 1.1, 0), r.CFrame.LookVector, arc.thrust * M * k, arc[3] * w, color, y.core, y.ink) return end
	Fx.slash(r.CFrame * CFrame.new(0, 0.5, 0.4), arc[1], arc[2] * k, arc[3] * w, color, sec, arc[4], y.ink, y.core, y.tex)
end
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
	if y.glitch then
		Glitch.send(r, C.arts.bug[3] + (heavy and lv * 0.5 or 0), k * ((heavy or s.last) and 1.35 or 0.9))
		if heavy then Glitch.grid(r.Position - Vector3.new(0, 2.7, 0), 5 + 2 * lv, 0.4); Fx.hit(0.25 + 0.2 * lv) end
		return
	end
	Swing.stroke(r, arc, k, on and 1.2 or 1, on and y.hot or lv > 1 and y == Style.mumei and Fx.heat[lv] or y.color, heavy and 0.30 + lv * 0.05 or y.life + 0.05, y, s.last or heavy)
	local feet, look = r.Position - Vector3.new(0, 2.6, 0), r.CFrame.LookVector
	if y.homura then -- 紅蓮：弧から炎が剥がれて走る。締めは、地が割れて火の柱が前へ
		Homura.wave(r.CFrame * CFrame.new(0, 0.5, 0.4), arc[1], arc[2] * k, arc[3] * (on and 1.2 or 1), y.life + 0.05, arc[4], (s.last or heavy) and 1.35 or 1, feet.Y)
		if s.last then Homura.split(r.Position + look * 1.2, look, on and 4.6 or 3.4, on and 1.2 or 1); Fx.sound("honoo_wareru", r, 0.8); Fx.hit(0.6) end
	end
	if y == Style.mukaebi and s.last then Hikitsune.dash(feet + look * 0.6 * M, feet + look * 5.6 * M, on and 2.6 or 2.1, 0.36) end -- 迎え火：締めの太刀から、火の狐が駆け出す
	if y.sanju and not heavy then Sanju.swing(r, s.step or 1, on) end
	if y.crows and (s.last or lv > 1) then Fx.crows(r.Position + look * 2, on and 6 or 3, look) end
	if y.gust then Fx.gust(r.Position + look * 1.5, look, (s.last and 7 or 4.5) * M, 60); if s.last then Fx.hoop(feet, 1.5, 11, 0.45, 0.5, y.color); Fx.dust(feet + look * 4, 1.2); Fx.rocks(feet + look * 4, 3, 0.5) end end
	if y.ripple then Fx.hoop(feet + Vector3.new(0, 0.15, 0), 0.8, s.last and 8 or 5, 0.55, 0.22, y.hot); if s.last then Fx.splash(feet + look * 3, 0.7) end end
	Fx.motes(y.motes, r.Position + r.CFrame.LookVector * 4 + Vector3.new(0, 0.6, 0), r.CFrame.RightVector * way + r.CFrame.LookVector, (s.last or lv > 1) and 1.3 or 0.6)
	if on and s.last then Fx.slash(r.CFrame * CFrame.new(0, 0.7, -1.2), -arc[1] * 0.6, arc[2] * 1.45, arc[3] * 0.6, y.hot, 0.36, not arc[4], y.ink, y.core, y.tex); Fx.card(r.Position + r.CFrame.LookVector * 3, "splat", 9, math.random(0, 360), y.deep, 0.4, 1.6, 1) end
	if y.quake and s.last then Fx.rocks(r.Position + r.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0), 4, 0.6); Fx.dust(r.Position + r.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0), 1.2); Fx.sound("slam", r, 0.45, 1.1); Fx.hit(0.7) end
	if lv == 3 then Fx.slash(r.CFrame * CFrame.new(0, 0.9, -1), 26, 12, 1.4, y.hot, 0.5, false, y.ink, y.core, y.tex); Fx.card(r.Position + r.CFrame.LookVector * 2, "ring", 9, 0, Fx.heat[3], 0.35, 2.6, 1.6) end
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
	if y.glitch then Glitch.hit(pos, big) else Fx.impact(pos, side, y.shin and k * 0.7 or k, hot) end
	if y.shin then Shinken.hit(y.shin, pos, side, big) end
	Fx.sound(paper and "cut_paper" or big and "cut_heavy" or "cut", pos, (big and 1 or 0.85) * math.min(1.1, y.cut[1]), (1 - lv * 0.06) * y.cut[2])
	Fx.motes(y.motes, pos, side, big and 1.6 or 0.9)
	if y.drain then Fx.drain(pos, tip, big and 7 or 4) end
	if y.crows and big then Fx.crows(pos, on and 5 or 3) end
	if y.ripple then Fx.hoop(pos, 0.4, big and 6 or 3.5, 0.35, 0.24, hot, workspace.CurrentCamera.CFrame.Rotation * CFrame.Angles(math.pi / 2, 0, 0)) end
	if y.gust and big then Fx.gust(pos, r.CFrame.LookVector, 6 * M, 70) end
	if paper and big then Fx.sound("cut_heavy", pos, 0.6) end
	local cut = side * (big and 6 + lv * 1.5 or 4) + Vector3.new(0, name == "heavy" and 0 or 2.6, 0)
	if not y.glitch then Fx.streak(pos - cut, pos + cut, big and 0.7 or 0.4, hot, big and 0.2 or 0.13) end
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
function Swing.enter(p: Vector3, y: any, blade: string, flash: ((Color3, number) -> ())?)
	Fx.sound("draw", p, 0.6); Fx.sound("kin", p, 0.7, 0.8)
	Fx.motes(y.motes or "ember", p, Vector3.yAxis, 1.4)
	if blade == "yakusoku" then Fx.sound("roar", p, 1, 0.92) elseif blade == "kyubi" then Fx.sound("roar_kitsune", p, 0.8, 1.1) elseif blade == "mukaebi" then Fx.sound("roar_kitsune", p, 0.6, 0.85); Fx.sound("suzu", p, 0.6, 0.7) elseif blade == "guren" then Fx.sound("roar_oni", p, 0.8, 0.8) elseif VOICE[blade] then Fx.sound("v_" .. VOICE[blade], p, 1, 0.8) end
	local g = p - Vector3.new(0, 2.6, 0)
	Fx.sound("musou", p, 1); Fx.sound(y.swing[1], p, 1, 0.8)
	Fx.card(p, "burst", 18, math.random(0, 360), y.hot, 0.4, 1.7, 4, true); Fx.card(p, "ring", 13, 0, y.hot, 0.5, 3, 2.4); Fx.card(p, "splat", 13, math.random(0, 360), Color3.fromRGB(6, 5, 7), 0.6, 1.8, 1)
	Fx.motes(y.motes or "ember", p, Vector3.yAxis, 3); Fx.leaves(g, Vector3.yAxis, 24); Fx.ring(g, 14, 0.35); Fx.rocks(g, 5, 0.6)
	for i = 0, 2 do Fx.slash(CFrame.new(p) * CFrame.Angles(0, i * 2.1, 0), i * 14, 10, 2.4, y.hot, 0.45, i == 1, y.ink, y.core, y.tex) end
	if y.quake then for i = 0, 4 do Fx.fissure(g, CFrame.Angles(0, i * 1.257, 0).LookVector, 5 * M, 30 * M) end; Fx.sound("slam", p, 1, 0.8) end -- 地が、放射に割れる
	if flash then Fx.hit(1.7); flash(y.hot, 0.45) end
end
-- 刀の技：遅れて走る風の刃 / 前へ裂ける地面 / 遅れて降る骨の一太刀 / 妖怪の一撃
function Swing.wind(p: Vector3, f: Vector3, n: number, mine: boolean)
	local y = Style.tsujikaze
	for i = 0, n - 1 do task.delay(i * 0.05, function() Fx.slash(CFrame.lookAt(p + f * (4 + i * 4 + (n == 1 and 4 or 0)), p + f * 30), i * 24 - (n == 1 and 0 or 24), 7 + i, 1.4, y.color, 0.32, i % 2 == 0, y.ink, y.core, y.tex) end) end
	Fx.leaves(p + f * 6, f, 16); Fx.sound("swing", p, 1, 1.35); if mine then Fx.hit(0.5) end
end
function Swing.crack(p: Vector3, f: Vector3, mine: boolean)
	Fx.fissure(p - Vector3.new(0, 2.7, 0), f, 8 * M, 26 * M); Fx.dust(p + f * 4 - Vector3.new(0, 2.6, 0), 1.4); Fx.rocks(p + f * 5 - Vector3.new(0, 2.6, 0), 6, 0.7); Fx.sound("crack", p, 1); if mine then Fx.hit(1.3) end
end
function Swing.rain(d: Vector3)
	local y = Style.honeshigure
	Fx.streak(d + Vector3.new(math.random(-3, 3), 26, math.random(-3, 3)), d, 0.8, y.hot, 0.2); Fx.motes("rain", d, Vector3.zero, 0.8); Fx.impact(d, Vector3.yAxis, 0.7, y.hot); Fx.sound("cut", d, 0.6, 0.9)
end
-- 濡羽：重ねるほど、羽が増える。n: いま何枚か
function Swing.pile(d: Vector3, n: number, y: any)
	if n < 2 then return end
	Fx.motes("feather", d, Vector3.yAxis, 0.2 + n * 0.14)
	if n >= 8 then Fx.crows(d, 2); Fx.slash(CFrame.new(d), math.random(-80, 80), 6.4, 2.2, y.hot, 0.26, math.random() < 0.5, y.ink, y.core, y.tex) end
end
-- 山颪：突風が、四方へ吹き抜ける。p: 体の中心
function Swing.gale(p: Vector3, mine: boolean, k: number?)
	local y, g = Style.yamaoroshi, p - Vector3.new(0, 2.6, 0)
	k = k or 1
	Fx.twister(g, 2.1 * M * k, 3.4 * M * k, y.color, 0.5)
	for i = 0, 2 do task.delay(i * 0.09, function() Fx.hoop(g + Vector3.new(0, 0.6 + i * 0.7, 0), 2, (15 - i * 2) * k, 0.55, 0.9 - i * 0.2, i == 1 and y.hot or y.color) end) end
	for i = 0, 7 do local a = i / 8 * 6.283; Fx.gust(p, Vector3.new(math.cos(a), 0, math.sin(a)), 5 * M * k, 62) end
	Fx.ring(g, 15 * k, 0.4); Fx.leaves(p, Vector3.yAxis, 26)
	Fx.sound("swing_yamaoroshi", p, 1, 0.75); Fx.sound("slam", p, 0.6, 1.15); Fx.sound("swing_heavy", p, 0.9, 0.7)
	if mine then Fx.hit(1.4) end
end
-- 水鏡：水の影が斬り返す。p: 影の立つ足元, q: 相手の足元, sec: 当たるまで
function Swing.shadow(p: Vector3, q: Vector3, sec: number, mine: boolean, twin: boolean?)
	local y = Style.mizukagami
	Spirit.echo(p, q, y, "mizukagami", twin and "mizukagami_3" or "mizukagami_4", twin and 0.30 or 0.40, sec)
	Fx.sound("splash", p, twin and 0.35 or 0.7, 1.15)
	if twin then return end
	task.delay(sec, function()
		local v = (q - p) * Vector3.new(1, 0, 1)
		local f = v.Magnitude > 0.1 and v.Unit or Vector3.zAxis
		local d = q + Vector3.new(0, 1.1 * M, 0)
		Fx.thrust(d - f * 6, f, 9, 1.8, y.hot, y.core, y.ink); Fx.motes("water", d, f, 2); Fx.impact(d, f, 1.2, y.hot); Fx.splash(q, 1.2)
		Fx.sound("cut_heavy", d, 0.8, 1.1); Fx.sound("splash", d, 0.8, 0.9)
		if mine then Fx.hit(0.9) end
	end)
end
-- 夜泣き：溜まった毒が弾け、八つの脚が突き立つ。d: 相手の胸
function Swing.burst(d: Vector3, mine: boolean)
	local y, g = Style.yonaki, d - Vector3.new(0, 1.0 * M, 0)
	Fx.sound("suzu", d, 0.8, 0.6); Fx.web(g, 9, y.hot, 0.6)
	for i = 0, 7 do task.delay(i * 0.022, function() local a = i / 8 * 6.283 + 0.4; Fx.leg(d + Vector3.new(0, 4, 0), g + Vector3.new(math.cos(a), 0, math.sin(a)) * 7, 0.75, y.hot, y.ink, 0.42) end) end
	task.delay(0.12, function()
		Fx.card(d, "burst", 13, math.random(0, 360), y.hot, 0.28, 1.8, 3.4, true); Fx.card(d, "splat", 12, math.random(0, 360), y.ink, 0.5, 1.7, 1); Fx.card(d, "ring", 7, 0, y.hot, 0.35, 2.8, 2)
		Fx.motes("venom", d, Vector3.yAxis, 3.4); Fx.venom(g, 5, 0.9); Fx.impact(d, Vector3.yAxis, 1.5, y.hot)
		Fx.sound("cut_heavy", d, 1, 0.78); Fx.sound("break", d, 0.55, 0.75); Fx.sound("spit", d, 0.8, 0.7)
		if mine then Fx.hit(1.5) end
	end)
end
-- 機織：太刀ごとに、糸が一本、相手へ掛かって張りつめる。n: 掛かっている数
function Swing.thread(d: Vector3, n: number, max: number)
	local y = Style.hataori
	local a, u = n * 2.4, (n % 5 - 2) * 0.5
	local dir = Vector3.new(math.cos(a), u * 0.7, math.sin(a)).Unit * (6.5 + n % 3)
	Fx.string(d + dir, d - dir * 0.9 + Vector3.new(0, 0.6, 0), 0.10, n >= max and y.hot or y.core, 1.6)
	Fx.sound("ito", d, 0.45, 0.8 + n * 0.06)
end
-- 掛かった糸を、一度に締める
function Swing.reel(d: Vector3, n: number, mine: boolean)
	local y = Style.hataori
	Fx.sound("ito", d, 0.9, 0.7); Fx.sound("ito", d, 0.7, 1.1)
	for i = 1, n do
		local a = i * 2.4
		local o = Vector3.new(math.cos(a), math.sin(i * 1.7) * 0.6, math.sin(a)).Unit * 9
		Fx.string(d + o, d, 0.16, i % 2 == 0 and y.hot or y.core, 0.30)
	end
	task.delay(0.16, function()
		local k = 0.5 + n * 0.1
		Fx.web(d - Vector3.new(0, 1.0 * M, 0), 5 + n * 0.5, y.hot, 0.6)
		Fx.card(d, "burst", 6 + n * 0.8, math.random(0, 360), y.hot, 0.28, 1.8, 3.2, true); Fx.card(d, "ring", 4 + n * 0.4, 0, y.core, 0.36, 2.8, 2)
		Fx.motes("silk", d, Vector3.yAxis, 1 + k * 2); Fx.impact(d, Vector3.yAxis, k, y.hot)
		Fx.sound("cut_heavy", d, 0.95, 1.05); Fx.sound("ito", d, 1, 1.5)
		if mine then Fx.hit(math.min(1.5, 0.6 + n * 0.1)) end
	end)
end
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
-- 炎の追い打ち（紅蓮の恵み）：斬った所から、溶岩の火が一息に噴く
function Swing.flare(d: Vector3, mine: boolean)
	local y = Style.guren
	Fx.sound("honoo_fuku", d, 0.5, 1.25)
	task.delay(0.2, function()
		Guren.blaze(d - Vector3.new(0, 0.5 * M, 0), 1.5 * M, 0.42, Vector3.new(0, 0.5 * M, 0)); Fx.card(d, "burst", 5, math.random(0, 360), y.hot, 0.18, 1.6, 2.6, true); Fx.motes("ember", d, Vector3.yAxis, 0.8)
		if mine then Fx.hit(0.5) end
	end)
end
-- 九つ火：そろった狐火が、続けて飛び込み、最後に青く燃え上がる。from: 使い手の向き, d: 相手の胸
function Swing.nine(from: CFrame, chest: Vector3, d: Vector3, mine: boolean)
	local y = Style.kyubi
	Fx.sound("swing_tsujikaze", from.Position, 0.8, 0.9)
	Fires.fly(from, chest, d, 9, 0.24, function(i, q)
		Fx.motes("foxfire", q, Vector3.yAxis, 0.45); Fx.sound("cut", q, 0.3, 1.2 + i * 0.04)
		if i < 9 then return end
		Fx.card(q, "burst", 13, math.random(0, 360), y.hot, 0.28, 1.8, 3.2, true); Fx.card(q, "ring", 7, 0, y.core, 0.36, 2.8, 2)
		Fx.motes("foxfire", q, Vector3.yAxis, 3); Fx.impact(q, Vector3.yAxis, 1.5, y.hot); Fx.geyser(q - Vector3.new(0, 1.0 * M, 0), 0.8, y.hot, y.deep)
		Fx.sound("cut_heavy", q, 0.95, 0.95); Fx.sound("soul", q, 0.6, 1.2)
		if mine then Fx.hit(1.4) end
	end)
end
-- 氷華：斬った所に、氷の椿が咲く。key: 使い手と番号, d: 所
local hana: { [string]: any } = {}
function Swing.plant(key: string, d: Vector3, blade: string?)
	if hana[key] then hana[key].stop() end
	if blade == "yuibi" then hana[key] = Toro.light(d, 1.5 + math.random() * 0.3, C.arts.tomoru[2]); Fx.sound("hi_tomoru", d, 0.5) return end -- 結灯：灯籠がともる
	if blade == "wadachi" then hana[key] = Waza.rut(d, C.arts.wadachi[2]); Fx.sound("wa_kizamu", d, 0.5) return end -- 轍：地に、二筋の焼け跡
	if blade == "yatsuka" then hana[key] = Waza.ware(d, C.arts.jiware[2]); Fx.sound("ji_naru", d, 0.45, 1.2) return end -- 八握：地が割れる
	if blade == "muen" then hana[key] = Abara.fire(d, C.arts.onibi[2]); Fx.sound("soul", d, 0.25, 1.5) return end -- 無縁：鬼火が残る
	if blade == "shirasawari" then hana[key] = Shoji.mark(d, C.arts.kage[2]); Fx.sound("te_tataku", d, 0.5) return end -- 白障：障子が浮かび、手の影が映る
	if blade == "guren" then hana[key] = Homura.scar(d, C.arts.yakedo[2]); Fx.sound("yakedo", d, 0.45) return end -- 紅蓮：溶けた傷が残る
	if blade == "mukaebi" then hana[key] = Mukaebi.light(d, 5.0 + math.random() * 0.9, C.arts.kitsunebi[2]); Fx.sound("hi_tomoru", d, 0.4, 0.85) return end -- 迎え火：狐火が残る
	hana[key] = Fx.hana(d, 1.9 + math.random() * 0.6, math.random(0, 360), C.arts.tsubaki[2] + 1.2)
	Fx.sound("hana_saku", d, 0.55)
end
local REEL: { [string]: any } = { wadachi = Waza.roll, yatsuka = Waza.thrust, muen = Abara.bite, shirasawari = Shoji.grab, guren = Homura.erupt, mukaebi = Mukaebi.flare }
-- 咲いた椿が砕ける。all: 溜め斬りで、まとめて散らす
function Swing.scatter(keys: { string }, all: boolean, mine: boolean, to: Vector3?, home: (() -> Vector3)?, blade: string?)
	local bite = REEL[blade or ""]
	if to and bite then -- 轍・八握・無縁・白障：残した跡が、まとめて牙をむく
		local l = {}
		for _, k in keys do local h = hana[k]; hana[k] = nil; if h and h.on then table.insert(l, h) end end
		if #l > 0 then bite(home and home() or to + Vector3.new(0, 0, 8), to, l, mine) end
		return
	end
	if to then -- 結灯：灯籠が、斬った相手へ一度に飛ぶ。少しの灯りは、使い手へ戻る
		local n, y = 0, Style.yuibi
		for _, k in keys do
			local h = hana[k]
			hana[k] = nil
			if h and h.on then n += 1; h.fly(to + Vector3.new(math.random(-8, 8), math.random(-8, 10), math.random(-8, 8)) / 10, n * 0.018, n % 2 * 2 - 1) end
		end
		if n == 0 then return end
		Fx.sound("hi_tobu", to, 0.8, 1.2)
		task.delay(0.24, function()
			local k = 0.6 + n * 0.09
			Fx.card(to, "burst", 6 + n * 0.8, math.random(0, 360), y.hot, 0.28, 1.8, 3, true); Fx.card(to, "ring", 4 + n * 0.4, 0, y.core, 0.36, 2.8, 2)
			Fx.motes("ember", to, Vector3.yAxis, 1 + n * 0.25); Fx.geyser(to - Vector3.new(0, 1.0 * M, 0), k * 0.8, y.hot, y.deep); Fx.impact(to, Vector3.yAxis, k, y.hot)
			Fx.sound("hi_tobu", to, 1, 0.75); Fx.sound("cut_heavy", to, 0.9, 1.0)
			if mine then Fx.hit(math.min(1.5, 0.6 + n * 0.1)) end
			if home then Fx.drain(to, home, math.ceil(n / 2)) end
		end)
		return
	end
	local y, n, sum = Style.hyoka, 0, Vector3.zero
	for i, k in keys do
		local h = hana[k]
		hana[k] = nil
		if not h then continue end
		n += 1; sum += h.at
		task.delay(all and 0.10 + i * 0.012 or 0, function() h.stop(true) end)
	end
	if n == 0 then return end
	local c = sum / n
	if not all then Fx.sound("hana_chiru", c, 0.55, 1.1) return end
	task.delay(0.12, function()
		local k = 0.6 + n * 0.09
		local g = c - Vector3.new(0, 1.0 * M, 0)
		Fx.card(c, "burst", 6 + n * 0.8, math.random(0, 360), y.hot, 0.26, 1.8, 3, true); Fx.card(c, "ring", 4 + n * 0.4, 0, y.core, 0.36, 2.8, 2)
		for i = 1, math.min(5, n) do local a = i * 2.4; Fx.bloom(g + Vector3.new(math.cos(a), 0, math.sin(a)) * (1.5 + i * 0.7), 0.6 + n * 0.05, 0.5) end
		Fx.chill(c, 2 * k); Fx.impact(c, Vector3.yAxis, k, y.hot)
		Fx.sound("hana_chiru", c, 1, 0.8); Fx.sound("cut_heavy", c, 0.9, 1.05)
		if mine then Fx.hit(math.min(1.5, 0.6 + n * 0.1)) end
	end)
end
-- 初日：刃にこもった熱が、地平の一線になって前へ走る。p: 体の中心, n: こもっていた熱（八で満ちる）
function Swing.dawn(p: Vector3, f: Vector3, n: number, mine: boolean)
	local y, g = Style.hatsuhi, p - Vector3.new(0, 2.6, 0)
	local side, k = f:Cross(Vector3.yAxis), 0.45 + n * 0.07
	Fx.sound("swing_hatsuhi", p, 1, 0.75); Fx.sound("kin", p, 0.5 * k, 0.9)
	for i = 0, 4 do task.delay(i * 0.035, function()
		local c = p + f * (4 + i * 5.2) + Vector3.new(0, 0.2, 0)
		local w = side * (5 + i * 3.4) * k
		Fx.streak(c - w, c + w, (1.5 - i * 0.16) * k, i % 2 == 0 and y.core or GOLD, 0.34); Fx.streak(c - w * 1.15, c + w * 1.15, (3.4 - i * 0.3) * k, y.hot, 0.24)
		if i % 2 == 0 then Fx.motes("ember", c, f, 1.5 * k) end
	end) end
	task.delay(0.14, function() -- 一線から、光が噴き上がる
		local c = g + f * 8
		for i = -3, 3 do local b = c + side * i * 3 * k; Fx.streak(b, b + (Vector3.yAxis + side * i * 0.16) * (17 - math.abs(i) * 2) * k, (1.5 - math.abs(i) * 0.2) * k, i % 2 == 0 and GOLD or y.hot, 0.42) end
		Fx.hoop(c, 1.5, 15 * k, 0.5, 0.8 * k, GOLD); Fx.dust(c, 1.4 * k)
		if n >= 8 then Fx.card(c + Vector3.new(0, 4, 0), "burst", 13, math.random(0, 360), GOLD, 0.3, 1.8, 3.2, true); Fx.sound("sho", p, 0.35, 1.5) end
		Fx.sound("cut_heavy", c, 0.95 * k, 0.95); Fx.sound("slam", c, 0.5 * k, 1.25)
		if mine then Fx.hit(0.6 + n * 0.1) end
	end)
end
function Swing.hand(d: Vector3, y: any, chest: (() -> Vector3)?): boolean
	local big = y == Style.yakusoku
	Fx.impact(d, Vector3.xAxis, big and 1.6 or 0.9, y.hot); Fx.motes(y.motes, d, Vector3.yAxis, big and 1.4 or 0.8)
	if big then Fx.card(d, "burst", 13, math.random(0, 360), y.hot, 0.25, 1.7, 3, true); Fx.card(d, "splat", 9, math.random(0, 360), y.ink, 0.45, 1.6, 1)
	else Fx.slash(CFrame.new(d), math.random(-80, 80), 6, 1.6, y.hot, 0.24, math.random() < 0.5, y.ink, y.core, y.tex) end
	Fx.sound(big and "cut_heavy" or "cut", d, big and 0.9 or 0.55, big and 0.75 or 1.1)
	if y.drain and chest then Fx.drain(d, chest, 4) end
	return big
end

function Swing.turn(o: any, t: number, a: number, k: number): (number, number) -- 回り込む角と、見上げる分（m）
	if o.god then local g = o.at[#o.at] - 2.7; if t > g then t = g + (t - g) * 0.22 end end -- 神が立っている間は、ほとんど回らない（正面から見上げる）
	if not o.turn then return a + t * k, 0 end
	local last = o.at[#o.at]
	local u = math.clamp((t - 0.6) / (last - 0.9), 0, 1)
	local v = math.clamp((t - last + (o.early or 0.2)) / 0.9, 0, 1)
	return o.turn[1] + (o.turn[2] - o.turn[1]) * u * u * (3 - 2 * u), (o.lift or 0) * v * v * (3 - 2 * v)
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
	if o.type and q.i >= #at - 1 and q.t > at[#at - 1] + 0.1 and not q.called then -- 打ち終えて、巨きな機神を呼ぶ
		q.called = true
		Fx.sound("robo", nil, 1); Fx.shake = math.max(Fx.shake, 0.7)
		for k = 0, 9 do task.delay(k * 0.06, function() if not q.off then Glitch.bits(low + r.CFrame.LookVector * 26 + Vector3.new(math.random(-9, 9), k * 2.4, math.random(-9, 9)), 1.8, Vector3.yAxis) end end) end
	end
	local n = q.i + 1
	if n == #at then
		local left = at[n] - q.t
		if left < (o.rise or 0.78) and q.big and not q.rose then q.rose = true; Spirit.hide(q.key, left + (q.w.god and 1.7 or 1.2)); if y.shin and left > 1.6 then stand(q.yaw, o.last[4]); p:play(y.guard, { fade = 0.25 }) end; q.big.rise(low, q.yaw, math.max(0.3, left)) end
		if left > 0 then Grand.hush(q, left, tip()) end
	end
	local lead = o.slow and 0.34 or 0.07
	if o.every and n < #at and (n - 1) % o.every > 0 then lead = 0 end -- 一振りの風が、続けて斬る
	if n < #at and q.t >= at[n] - lead then
		q.i = n
		local cf = CFrame.lookAt(mid, mid + r.CFrame.LookVector)
		if o.type then -- 開発者：離れて立ち、打ち込む。相手の足元に格子が走り、体が少しずつ壊れていく
			if n == 1 then stand(q.yaw, o.near); p:play(o.clips[1][1], { fade = 0.12 }); Glitch.grid(low, 13, at[#at] - q.t) end
			Fx.sound(y.swing[1], r, 0.8, 0.9 + n * 0.05); Glitch.word(r.Position + r.CFrame.RightVector * math.random(-30, 30) / 10 + Vector3.new(0, 1.5 + n * 0.3, 0), 1.1, 0.7)
			task.delay(lead, function() if not q.off then Glitch.hit(mid + Vector3.new(0, n % 4 * 1.6 - 2, 0), n % 3 == 0) end; hurt(n, 1) end)
		elseif o.rain then -- 骨時雨：上段に構えたまま。骨の太刀が、空から降る
			if n == 1 then stand(q.yaw, o.near); p:play(o.clips[1][1], { fade = 0.12 }); Fx.sound("kin", r, 0.8, 0.7) end
			local d = Vector3.new(math.random(-20, 20) / 10, 0, math.random(-20, 20) / 10) * M * 0.8
			task.delay(0.02, function() Fx.streak(mid + d + Vector3.new(math.random(-4, 4), 34, math.random(-4, 4)), mid + d - Vector3.new(0, 4, 0), 1.3, n % 2 == 0 and y.hot or y.core, 0.26); Fx.dust(low + d, 0.5) end)
			Fx.sound(y.swing[1], mid, 0.5, 1.1 + n * 0.03)
			task.delay(lead, hurt, n, 1)
		elseif o.legs then -- 夜泣き：低く構えたまま、八つの脚が順に突き立つ
			if n == 1 then stand(q.yaw, o.near); p:play(o.clips[1][1], { fade = 0.12 }); Fx.sound("suzu", r, 0.9, 0.7); Fx.web(low, 12, y.hot, 1.0) end
			local a = q.yaw + n * 2.356
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			Fx.leg(mid + Vector3.new(0, 15, 0) + out * 1.5, mid + out * 1.2, 1.3, y.hot, y.ink, 0.5)
			Fx.sound(y.swing[1], mid, 0.7, 0.9 + n * 0.05); Fx.sound("stamp", mid, 0.6, 1.1)
			task.delay(lead, function() hurt(n, 1.15); Fx.dust(low, 0.7) end)
		elseif o.fires and n > o.fires then -- 九つ火：大狐の前に立ち、狐火を飛ばす
			if n == o.fires + 1 then stand(q.yaw, o.last[4]); p:play(y.guard, { fade = 0.18 }) end
			Fires.fly(r.CFrame, r.Position + Vector3.new(0, 1.2, 0), mid, 3, math.max(0.12, lead + 0.12), function(_, d) Fx.motes("foxfire", d, Vector3.yAxis, 0.5) end)
			Fx.sound(y.swing[1], r, 0.4, 1.1 + n * 0.03)
			task.delay(lead + 0.06, hurt, n, 1.1)
		elseif o.every and (n - 1) % o.every > 0 then -- 山颪：扇の風が、二度三度と裂く
			Fx.slash(cf + Vector3.new(0, n % 3 * 1.6 - 1.6, 0), n * 23 % 40 - 20, 12, 4.2, n % 2 == 0 and y.hot or y.color, 0.36, n % 2 == 0, y.ink, y.core, y.tex)
			Fx.gust(mid, r.CFrame.LookVector, 8 * M, 80)
			hurt(n, 1.2)
		elseif o.pass and n > o.pass then -- 辻風：刀を納めた後、斬った跡が一度に開く
			Fx.slash(cf, n * 71 % 180 - 90, 11, 2.0, n % 2 == 0 and y.hot or y.color, 0.4, n % 2 == 0, y.ink, y.core, y.tex)
			task.delay(lead, hurt, n, 1.2)
		else
			stand(q.yaw + n * o.turn, o.near)
			local m = o.clips[(o.every and (n - 1) // o.every or n - 1) % #o.clips + 1]
			if o.crows then Fx.crows(r.Position, 2, (c - r.Position).Unit) end
			if o.star then -- 機織：杼のように行き来して、相手のまわりに星の形に糸を張る
				local from, to = q.pin or r.Position, r.Position
				q.pin = to
				if n > 1 then for k = 0, 2 do Fx.string(from + Vector3.new(0, k * 1.5 - 1.4, 0), to + Vector3.new(0, k * 1.5 - 1.4 + (n % 3 - 1) * 0.8, 0), k == 1 and 0.20 or 0.09, k == 1 and y.hot or y.core, at[#at] - q.t) end end
				Fx.sound("ito", mid, 0.7, 0.8 + n * 0.07)
			end
			if o.twin then local b = c * 2 - r.Position; Swing.shadow(b - Vector3.new(0, 2.8, 0), low, 0.2, true, true) end
			swing(m, lead, o.speed, 0.04)
			Spirit.strike(q.key, n, false, m[1], o.speed)
			task.delay(math.max(0, lead - 0.07), function() Fx.slash(cf, n * 67 % 180 - 90, o.slow and 11 or 7.5, o.slow and 4.4 or 2.2, n % 2 == 0 and y.hot or y.color, o.slow and 0.4 or 0.26, n % 2 == 0, y.ink, y.core, y.tex) end)
			Fx.sound(y.swing[1], r, 0.7, y.swing[3] * 1.1)
			task.delay(lead, function()
				hurt(n, o.slow and 1.8 or 1.1)
				if o.gust and not q.off then Fx.twister(low, 2.4 * M, 3 * M, y.color, 0.34); Fx.gust(mid, r.CFrame.LookVector, 9 * M, 80); Fx.dust(low, 2); Fx.sound("slam", mid, 0.7, 1.1); Fx.hit(1.3)
				elseif o.slow and not q.off then Fx.fissure(low, r.CFrame.LookVector, 6 * M, 30 * M); Fx.rocks(low, 7, 0.9); Fx.dust(low, 1.8); Fx.sound("slam", mid, 0.9); Fx.hit(1.4) end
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
		Fx.slash(cf, main[1], 16, 6, y.color, 0.6, main[4], y.ink, y.core, y.tex); Fx.slash(cf, 58, 12, 4, y.hot, 0.5, false, y.ink, y.core, y.tex); Fx.slash(cf, -62, 12, 4, y.hot, 0.5, true, y.ink, y.core, y.tex)
		local side = CFrame.Angles(0, 0, math.rad(main[1]))
		local dir = (cf.Rotation * side).RightVector * 34
		Fx.streak(mid - dir, mid + dir, 2.4, y.core, 0.5)
		Fx.impact(mid, r.CFrame.RightVector, 2.4, y.hot); Fx.sound("cut_heavy", mid, 1, y.cut[2]); Fx.sound("final", mid, 1); Fx.sound("break", mid, 0.6, 0.8); Fx.sound(y.swing[1], r, 1, 0.85)
		Fx.motes(y.motes or "ember", mid, Vector3.yAxis, 4); Fx.ink(mid, r.CFrame.LookVector, 2.6); Fx.dust(low, 2); Fx.rocks(low, 8, 0.9)
		if not y.tex then Fx.papers(low, y == Style.shiranagashi and 60 or y == Style.mumei and 26 or 8) end
		if y.quake then for i = -1, 1 do Fx.fissure(low, (r.CFrame * CFrame.Angles(0, i * 0.6, 0)).LookVector, 10 * M, 34 * M) end; Fx.sound("slam", mid, 1, 0.8); Fx.sound("crack", mid, 1) end
		if y.drain then Fx.drain(mid, function() return r.Position + Vector3.new(0, 1, 0) end, 18) end
		if main.thrust then Fx.thrust(r.Position + Vector3.new(0, 1, 0), r.CFrame.LookVector, 26, 3.4, y.hot, y.core, y.ink) end
		if o.rain then for i = 1, 10 do task.delay(i * 0.03, function() local d = Vector3.new(math.random(-12, 12), 0, math.random(-12, 12)); Fx.streak(mid + d + Vector3.new(0, 30, 0), mid + d - Vector3.new(0, 4, 0), 0.7, y.hot, 0.3) end) end end
		Fx.hit(1.7)
		Grand.boom(q, low, r.CFrame.LookVector)
		q.final(r.CFrame.LookVector)
	end
end
return Swing
