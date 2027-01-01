-- 陽子編二章の仕掛けを、本物の Quest・Mobs と、自分で進める時計で通す: cd rbx && lune run tests/dan13.luau（土台は yu.luau と同じ）
local fs, lu, pr = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local bad, n = 0, 0
local function ok(v: any, s: string) n += 1; if not v then bad += 1; print("だめ", s) end end
local function run(path: string, env: any): any return lu.load(fs.readFile(path), { debugName = path, environment = env })() end
-------------------------------------------------- 時計
local T, jobs = 1000, {}
local function resume(co: any) local good, e = coroutine.resume(co); if not good then ok(false, "落ちた " .. tostring(e)) end end
local task_ = {
	wait = function(s) table.insert(jobs, { T + math.max(s or 0, 0.03), coroutine.running() }); coroutine.yield(); return s end,
	spawn = function(f, ...) local a = { ... }; local co = coroutine.create(function() f(table.unpack(a)) end); resume(co); return co end,
}
task_.delay = function(s, f) table.insert(jobs, { T + s, coroutine.create(f) }) end
local each: (() -> ())? = nil
local function go(sec: number)
	local to = T + sec
	while T < to do
		T += 0.05
		local l = jobs; jobs = {}
		for _, j in l do if j[1] <= T then resume(j[2]) else table.insert(jobs, j) end end
		if each then each() end
	end
end
-------------------------------------------------- 作り物の部品
local V = {}; V.__index = function(v, k) if k == "Magnitude" then return math.sqrt(v.X ^ 2 + v.Y ^ 2 + v.Z ^ 2) elseif k == "Unit" then return v / v.Magnitude end return nil end
local function vec(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V) end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end; V.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b) if type(b) == "number" then return vec(a.X * b, a.Y * b, a.Z * b) end return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end; V.__div = function(a, b) return vec(a.X / b, a.Y / b, a.Z / b) end
local function inst() local at = {}; return { at = at, SetAttribute = function(_, k, v) at[k] = v end, GetAttribute = function(_, k) return at[k] end, Destroy = function(s) s.gone = true end } end
local rnd = { new = function() return { NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
local Dan13 = run("src/shared/Dan13.luau", {})
local M = 3.2
local real8 = run("src/shared/Stage23.luau", {})
local pt = real8.pt
local free = { data = {} }
local hit = { kind = "arc", from = 0.5, to = 0.7, r = 3, ang = 60, dmg = 1 }
local function atk(q: any): any local a = { clip = "a", speed = 1, lock = 0.2, stop = 1.4, range = { 0, 99 }, w = 1, hits = { hit } }; for k, v in q do a[k] = v end; return a end
local C: any = { M = M, level = { { hp = 1, pace = 1, speed = 1, crowd = 0, more = 0 } }, boss = { weak = 1.2 }, foe = { posture = 100, decay = 1.4, parry = 26, jorogumo = { fall = 5 } }, mobs = {
} }
do -- 本物の数字は、Config の行から読む
	local s = fs.readFile("src/shared/Config.luau")
	for _, k in { "yotsuashi", "kageboshi", "uwabaki", "tobibako", "danhen", "dankazoe" } do local q = string.match(s, "\n\t" .. k .. " = (%b{})"); C.mobs[k] = lu.load("return " .. q)() end
	for _, k in { "tobibako", "dankazoe" } do local q = string.match(s, "%f[%w]" .. k .. " = (%b{})", string.find(s, "C.foe = ", 1, true)); C.foe[k] = lu.load("return " .. q)() end
end
local Stage: any = { n = 23, raid = 20, yo1 = 21, yo2 = 23, path = real8, P = { gates = {}, start = { 0, 0 } }, h = function() return 0 end, y = function() return 0 end, at = function(x, y) return vec(-x * M, 0, y * M) end }
local body = { Parent = { Name = "p1" }, Position = vec(0, 0, 0) }
local me = { 0, 0 }
local function stand(x: number, y: number) me[1], me[2] = x, y; body.Position = vec(-x * M, 0, y * M) end
local motion = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return { "clip", k } end }) end })
local Shared = { Config = "Config", Stage = "Stage", Rules = "Rules", Dan13 = "Dan13", Kosha = "Kosha", Story = "Story", Motion = motion, Path = "Path", Room = "Room" }
local mods: any = { Config = C, Stage = Stage, Dan13 = Dan13 }
local env: any = setmetatable({ Vector3 = { new = vec }, Random = rnd, task = task_, workspace = { GetServerTimeNow = function() return T end, FindFirstChild = function() return nil end }, Instance = { new = inst }, script = { Parent = { Mobs = "Mobs", Room = "Room" } } }, {})
env.game = { GetService = function(_, k) return k == "HttpService" and { JSONEncode = function() return "" end } or { Shared = Shared } end }
env.require = function(x) if type(x) == "table" then return { n = 60, loop = true, speed = 1, root = table.create(200, 0) } end return mods[x] end
mods.Room = { clues = {}, note = {} }
mods.Story = run("src/shared/Story.luau", env)
mods.Rules = run("src/shared/Rules.luau", env)
mods.Rules.keep = function(_, x, y) return x, y end
mods.Mobs = run("src/server/Mobs.luau", env)
local Mobs = mods.Mobs
local said = {}
local function cast(k, ...) table.insert(said, { k, ... }); if k == "warp" then local x, y = ...; stand(x, y) end end
local function told(k: string): any for i = #said, 1, -1 do if said[i][1] == k then return said[i] end end return nil end
local at: any = {}
local State = { GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end }
Mobs.init({ SetAttribute = function() end } :: any, function() return { body } end, cast)
-------------------------------------------------- 本物の Chapter の代わり（待ち合わせの形だけ同じ）
local hurt, clues = 0, {}
local Ch: any = { run = 1, step = "", quiet = function() return true end, stop = function() end, resume = function() end, hurt = function(x, y, d) hurt += d end }
Ch.set = function(s) Ch.step = s end
Ch.clue = function(id) if not clues[id] then clues[id] = true; at.Clues ..= "," .. id end end
Ch.waves = function(_, list, x, y, _, done)
	task_.spawn(function()
		for i, w in list do at.Wave = i; for _, k in w do Mobs.spawn(k, x, y) end; repeat task_.wait(0.2) until Mobs.count == 0; task_.wait(1) end
		done()
	end)
end
run("src/server/Quest.luau", env)(Ch, State, cast, function() end)
Ch.begin()
each = function() Ch.tick({ me }, T) end
local function first(): any for _, m in Mobs.live do if not m.def.still then return m end end return nil end
local function kill() for id, m in Mobs.live do if not m.def.still then Mobs.damage(id, 1e6) end end end
-------------------------------------------------- 決まり
for k, a in Dan13.atari do
	ok(a >= 3 and a <= Dan13.n - 1, "当たりの段は、手前にも先にも段がある")
	ok(k == 1 or a ~= Dan13.atari[k - 1], "階ごとに、場所が変わる")
	local c = Dan13.mid(a)
	ok(Dan13.at(c) == a and Dan13.fumu(k - 1, c - 0.1, c), "踏んだ"); ok(Dan13.fumu(k - 1, c - 0.3, c + 0.3), "駆け抜けても、踏んだ"); ok(not Dan13.fumu(k - 1, c - 0.5, c - 0.4) and not Dan13.fumu(k - 1, c + 0.4, c + 0.5), "隣の段"); ok(not Dan13.fumu(k - 1, c + 0.4, c - 0.3), "またいで戻る分は、数えない")
end
ok(Dan13.at(-211) == 0 and Dan13.at(-198) == 14 and math.abs(Dan13.top + 201) < 1e-6, "段の外")
do
	local seen, last = {}, 0
	for e = 0, 4, 0.01 do local k = Dan13.lit(e); ok(k >= last or k == 0, "数えが戻る"); if k > 0 then last = k; seen[k] = true end end
	ok(#seen == 13, "十三まで光る"); ok(Dan13.lit(0) == 0 and Dan13.lit(Dan13.OVER + 0.01) == 0, "光の外")
	for id = 1, 8 do local was, jump = 0, 0; for k = 1, 13 do ok(Dan13.koe(k, false, id) == k, "弱る前は、嘘をつかない"); local v = Dan13.koe(k, true, id); ok(v >= was and v <= 13, "口の数"); if v > was + 1 then jump += 1 end; was = v end; ok(jump == 1, "一度だけ飛ぶ") end
end
do local c = { 0, 0, 0 }; for i = 0, 999 do c[Dan13.kaga(i / 1000)] += 1 end; ok(c[1] > 300 and c[2] > 300 and c[3] > 300 and Dan13.kaga(1) == 3, "鏡は、三枚とも当たりになる") end
-------------------------------------------------- 通し
Ch.owari = function() Ch.ended = true end
local function step(s: string, why: string) ok(Ch.step == s, why .. "（今は " .. Ch.step .. "）") end
local function pick(k: string): any for _, m in Mobs.live do if m.kind == k then return m end end return nil end
step("start", "始まり"); stand(1, -211); Ch.look("toban", 1, -211); ok(clues.toban, "当番の板"); Ch.look("koeru", 0, -211); ok(at.Kai == 0, "下からは、上りきれない")
for k = 1, 3 do go(2); step("start", "階段"); stand(0, -200.6); Ch.look("koeru", 0, -200.6); ok(at.Kai == k, "上った数 " .. k); if k < 3 then ok(me[2] == pt.shita[2], "次の階の下へ") end end
step("rouka", "廊下へ"); ok(me[2] == -180.5, "廊下の端"); go(4); ok(Mobs.count == 2, "上履きが二つ " .. Mobs.count)
do
	local l = {}; for id, m in Mobs.live do table.insert(l, id) end; table.sort(l)
	ok(Mobs.live[l[1]].o.at.Ashi ~= Mobs.live[l[2]].o.at.Ashi, "左と右")
	Mobs.damage(l[1], 1e6); ok(told("y2_soroi") == nil, "片方だけ"); go(1); Mobs.damage(l[2], 1e6); ok(told("y2_soroi") ~= nil, "揃った")
	go(4); ok(Mobs.count == 3, "二組目"); table.clear(said); local u = {}; for id, m in Mobs.live do if m.def.ashi then table.insert(u, id) end end
	go(3); for _, id in u do Mobs.damage(id, 1e6) end; ok(told("y2_soroi") ~= nil, "揃った二組目"); local y = pick("yotsuashi"); ok(y.react ~= nil and y.open > T, "仲間が止まる"); kill(); go(4); ok(pick("kageboshi") ~= nil, "写真機が一度"); kill(); go(4)
end
step("kagami", "鏡の踊り場"); ok(me[2] == pt.kagami[2], "踊り場へ")
for i = 1, 3 do if i ~= at.Kaga then stand(pt["kaga" .. i][1], pt["kaga" .. i][2] - 1); Ch.look("kaga" .. i, me[1], me[2]); ok(told("y2_kaga")[2] == false, "偽の鏡"); step("kagami", "偽の鏡"); go(1.5) end end
do local q = pt["kaga" .. at.Kaga]; Ch.look("kaga" .. at.Kaga, 0, -139); stand(q[1], q[2] - 1); Ch.look("kaga" .. at.Kaga, me[1], me[2]); ok(told("y2_kaga")[2] == true, "窓"); go(3); step("tobi", "用具置き場"); ok(me[2] == pt.yoguto[2], "用具置き場へ") end
go(5); do
	local m = pick("tobibako"); ok(m ~= nil, "跳び箱"); stand(0, -110); Mobs.damage(m.uid, m.max * 0.1)
	local function dan(): any for _ = 1, 400 do go(0.1); if Mobs.count == 3 then return true end end return false end
	ok(dan() and m.o.at.Dan == 2, "段を二つ飛ばす")
	local p = {}; for id, q in Mobs.live do if q.def.hen then table.insert(p, id) end end
	local _, _, dead = Mobs.damage(p[1], 50); ok(not dead and told("y2_kiru")[3] == 1, "一つ斬った"); ok(m.tsumi ~= nil, "まだ積める"); Mobs.damage(p[2], 50); ok(told("y2_kuzure") ~= nil and m.open > T, "崩れる"); go(0.3); ok(m.plan.clip == "kneel", "膝をつく " .. m.plan.clip); go(6.2); ok(m.o.at.Dan == 0 and Mobs.count == 1, "元の高さ")
	ok(dan(), "また飛ばす"); table.clear(said); for id, q in Mobs.live do if q.def.hen then Mobs.damage(id, 50) break end end
	for _ = 1, 120 do go(0.1); if told("y2_tsumu") then break end end; ok(told("y2_tsumu") ~= nil and told("y2_tsumu")[3] == 1, "一段足りないまま積む"); go(0.2); ok(m.plan.attack == 4, "低い落下 " .. tostring(m.plan.attack))
	go(3); ok(dan(), "三度目"); table.clear(said); for _ = 1, 120 do go(0.1); if told("y2_tsumu") then break end end; ok(told("y2_tsumu")[3] == 2, "七段まで"); go(0.2); ok(m.plan.attack == 5, "高い落下"); ok(Mobs.count == 1, "段が片づく"); kill(); go(4)
end
step("ban", "戸の前"); ok(me[2] == pt.banto[2], "戸の前へ"); stand(pt.ban[1] + 0.5, pt.ban[2]); Ch.look("to", 0, -81.5); step("ban", "札の前には、開かない"); Ch.look("kugi", me[1], me[2]); ok(clues.kugi, "釘"); Ch.look("fuda", me[1], me[2]); step("kaidan", "札を掛けた"); stand(0, -82.5); Ch.look("to", 0, -82.5); step("last", "屋上へ"); ok(me[2] == pt.okujo[2], "屋上")
go(3); step("last", "近づくまで、始まらない"); stand(0, 255); go(2); step("boss", "段数え")
do
	local m = pick("dankazoe"); ok(m ~= nil, "段数え"); m.hp = m.max * 0.9
	local function kazu(): boolean for _ = 1, 600 do go(0.05); if m.plan.clip == "kazoe" then return true end end return false end
	ok(kazu(), "数え始める"); ok(not Mobs.tomeru(m), "まだ光っていない"); go(2); ok(Mobs.tomeru(m), "光った段を斬る"); go(0.3); ok(m.plan.clip == "kneel" and m.open > T and told("y2_tomaru"), "数え直し"); ok(not Mobs.tomeru(m), "二度は止まらない")
	ok(kazu(), "また数える"); local a = nil; for _ = 1, 200 do go(0.05); if m.plan.attack == 4 then a = true break end end; ok(a, "十三で、打ちつける"); ok(not m.rage, "まだ嘘をつかない")
	m.hp = m.max * 0.4; go(5); ok(m.rage and told("y2_uso"), "数を飛ばし始める"); ok(kazu() and m.o.at.Uso == true, "嘘の数")
	Mobs.damage(m.uid, 1e7); go(0.5); step("kotae", "十二で止まる"); ok(told("y2_juni"), "十二"); Ch.look("jusan", 0, 255); Ch.look("kiru", 0, 255); ok(at.Kotae == 1, "選ぶのは一度"); go(4); ok(m.dead, "静まる"); go(6); step("ita", "板が残る")
end
stand(pt.dan[1], pt.dan[2] - 1); Ch.look("ita", me[1], me[2]); go(4); step("nagame", "屋上の端へ"); Ch.look("nagame", 0, 262); step("nagame", "遠くからは"); stand(0, 270); Ch.look("nagame", 0, 270); step("hiku", "鳥居"); go(5); ok(Ch.ended, "章が終わる")
do -- 段ごとに、戻る所がある
	local St, q = fs.readFile("src/shared/Stage.luau"), fs.readFile("src/server/Quest.luau")
	local i = string.find(St, "kagami = { 0, -139.2 }", 1, true) :: number; local row = string.sub(St, i - 80, i + 400)
	local a_ = string.find(q, "if n == Stage.yo2 then", 1, true) :: number; local part, seen = string.sub(q, a_, string.find(q, "\n\t%-%-%-%-%-", a_) :: number), 0
	for _, f in { 'set%("(%w+)"%)', 'done%("(%w+)"' } do for k in string.gmatch(part, "[^%w]" .. f) do seen += 1; ok(string.find(row, "[ {]" .. k .. " = {") ~= nil, "戻る場所が無い " .. k) end end; ok(seen > 8, "段を読めていない")
end
do -- 倒れて戻る場所が、壁や小屋の中になっていないか
	local fs = require("@lune/fs")
	local St, S23 = fs.readFile("src/shared/Stage.luau"), fs.readFile("src/shared/Stage23.luau")
	local i = string.find(St, "start = { 0, -211 }", 1, true) :: number; local row = string.sub(St, i, string.find(St, "gates", i, true) :: number)
	local seen, walls = 0, 0
	for k, x, y in string.gmatch(row, "(%w+) = { ([%-%d%.]+), ([%-%d%.]+) }") do
		seen += 1
		for a, b, c, yaw, _, w, d, h in string.gmatch(S23, "{ ([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+), \"House\" }") do
			walls += 1
			if tonumber(yaw) ~= 0 then continue end
			local low = (tonumber(c) :: number) - (tonumber(h) :: number) / 2 < 1.5
			ok(not (low and math.abs(tonumber(x) :: number - tonumber(a) :: number) < tonumber(w) :: number / 2 + 0.3 and math.abs(tonumber(y) :: number - tonumber(b) :: number) < tonumber(d) :: number / 2 + 0.3), "壁の中へ戻る " .. k)
		end
	end
	ok(seen >= 12 and walls > 100, "戻る場所の数 " .. seen .. " " .. walls)
end
print("検査", n, "不合格", bad)
