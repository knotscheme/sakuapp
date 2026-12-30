-- 八章の仕掛けを、本物の Quest・Mobs と、自分で進める時計で通す: cd rbx && lune run tests/yu.luau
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
local Yu, Rules = run("src/shared/Yu.luau", {}), nil
local M = 3.2
local real8 = run("src/shared/Stage8.luau", {})
local pt = real8.pt
local free = { data = {} }
local hit = { kind = "arc", from = 0.5, to = 0.7, r = 3, ang = 60, dmg = 1 }
local function atk(q: any): any local a = { clip = "a", speed = 1, lock = 0.2, stop = 1.4, range = { 0, 99 }, w = 1, hits = { hit } }; for k, v in q do a[k] = v end; return a end
local C: any = { M = M, level = { { hp = 1, pace = 1, speed = 1, crowd = 0, more = 0 } }, boss = { weak = 1.2 }, foe = { posture = 100, decay = 1.4, parry = 26, jorogumo = { fall = 5 } }, mobs = {
	akaname = { hp = 100, body = 0.5, move = "run", v = 2, near = 2, flinch = 40, attacks = { atk({ wet = true, clip = "suberu" }), atk({}) } },
	bakedanuki = { hp = 2000, body = 1, move = "run", v = 2, near = 2, flinch = 1e9, big = true, area = { 0, -100, 5.6 }, boo = 1, attacks = { atk({}) } },
	kama = { hp = 1, body = 0.8, move = "run", v = 0, near = 1, flinch = 1e9, big = true, still = "kama", attacks = {} },
	ungaikyo = { hp = 1000, body = 1, move = "run", v = 2, near = 2, flinch = 1e9, big = true, crack = true, react = { kneel = { "kneel", 3.4, 1 } }, attacks = { atk({ echo = "karui", clip = "e1" }), atk({ echo = "tame", clip = "e2" }), atk({ echo = "ougi", clip = "e3" }) } },
	nue = { hp = 8000, body = 1, move = "run", v = 2, near = 2, flinch = 1e9, big = true, boss = true, souls = true, area = { 0, 43, 8 }, attacks = { atk({ soul = "mio", clip = "saru" }), atk({ soul = "genji", clip = "tora" }), atk({ soul = "otama", clip = "hebi" }), atk({ clip = "naku" }) } },
} }
do -- 本物の数字は、Config の行から読む
	local s = fs.readFile("src/shared/Config.luau")
	for _, k in { "bakedanuki", "nue" } do local q = string.match(s, "%f[%w]" .. k .. " = (%b{})", string.find(s, "C.foe = ", 1, true)); C.foe[k] = lu.load("return " .. q)() end
end
local Stage: any = { n = 8, raid = 20, path = real8, P = { gates = {}, start = { 0, 0 } }, h = function() return 0 end, y = function() return 0 end, at = function(x, y) return vec(-x * M, 0, y * M) end }
local body = { Parent = { Name = "p1" }, Position = vec(0, 0, 0) }
local me = { 0, 0 }
local function stand(x: number, y: number) me[1], me[2] = x, y; body.Position = vec(-x * M, 0, y * M) end
local motion = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return { "clip", k } end }) end })
local Shared = { Config = "Config", Stage = "Stage", Rules = "Rules", Yu = "Yu", Story = "Story", Motion = motion, Path = "Path", Room = "Room" }
local mods: any = { Config = C, Stage = Stage, Yu = Yu }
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
for _, w in Yu.WAYS do local x, y = Yu.lean(w); local e = Yu.exits[w]; ok(x * e[1] + y * e[2] < 0, "灯が、湯気の方へ倒れる"); for i = 0, 9 do ok(Yu.next(w, i / 10) ~= w, "同じ向きが続く") end; ok(Yu.exit(pt.tsuji, pt.tsuji[1] + e[1], pt.tsuji[2] + e[2]) == w, "出口の向き") end
local right = ""; for _, w in Yu.words do right ..= w.of end
ok(Yu.sorted(right) == 9 and Yu.sorted("111111111") == 3 and Yu.sorted("12") == -1 and Yu.sorted("12345678x") == -1, "独り言の数え方")
-------------------------------------------------- 舞台：仕掛けの点へ、歩いて手が届くか
do
	local R = run("src/shared/Rules.luau", env)
	local function free(x: number, y: number): boolean local a, c = R.keep(real8, x, y, 0.45); return (a - x) ^ 2 + (c - y) ^ 2 < 1e-4 end
	local function reach(a: any, b: any, r: number): boolean -- 25cm の升を、a から歩いて広げる
		local q, seen, k = { { math.round(a[1] * 4), math.round(a[2] * 4) } }, {}, 1
		while q[k] do
			local x, y = q[k][1], q[k][2]; k += 1
			if ((x / 4 - b[1]) ^ 2 + (y / 4 - b[2]) ^ 2) ^ 0.5 < r then return true end
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do local u, v = x + d[1], y + d[2]; local id = u * 10000 + v; if not seen[id] and free(u / 4, v / 4) then seen[id] = true; table.insert(q, { u, v }) end end
		end
		return false
	end
	local hall = { pt.tsuji[1], pt.tsuji[2] - 6 }
	for _, e in { { pt.start, pt.choba, 1 }, { pt.start, pt.okami, 3.6 }, { pt.choba, pt.yado, 3.6 }, { pt.choba, pt.guchi, 0.9 }, { hall, pt.oke1, 2 }, { hall, pt.oke2, 2 }, { pt.yudono0, pt.yudono, 1 }, { pt.yudono0, pt.tekagami, 3.6 }, { pt.yudono0, pt.sen1, 3.6 }, { pt.yudono0, pt.sen2, 3.6 }, { pt.yudono0, pt.kagami, 4 }, { pt.kyaku0, pt.fuda, 1 }, { pt.kyaku0, { -4.6, -70 }, 1 }, { pt.kyaku0, { 0, -70 }, 1 }, { pt.kyaku0, { 4.6, -70 }, 1 }, { pt.futari0, pt.futari, 4 }, { pt.you0, pt.you, 3.6 }, { pt.oku0, pt.oku, 1 } } do ok(reach(e[1], e[2], e[3]), "歩いて届かない " .. e[2][1] .. "," .. e[2][2]) end
	for _, w in Yu.WAYS do local e = Yu.exits[w]; ok(reach(hall, { pt.tsuji[1] + e[1], pt.tsuji[2] + e[2] }, 1), "廊下の先へ行けない " .. w) end
	for k, q in real8.shima do ok(k == 1 or reach(pt.oku0, { q[1], q[2] }, 1.4), "畳へ行けない " .. k) end
	for _, p in { "choba", "yudono0", "kyaku0", "futari0", "you0", "oku0" } do ok(free(pt[p][1], pt[p][2]), "入り口が道の外 " .. p) end
end
-------------------------------------------------- 道筋
stand(0, -200); go(0.2); ok(Ch.step == "start", "始まり"); stand(0, -174); go(0.2); ok(Ch.step == "choba", "帳場")
stand(1.6, -174.6); Ch.look("yado", 1.6, -174.6); ok(Ch.step == "choba", "女将より先に宿帳"); Ch.look("okami", 1.6, -174.6); Ch.look("yado", 1.6, -174.6); ok(Ch.step == "rouka" and at.Way ~= "", "廊下へ")
local function walk(w: string) local e = Yu.exits[w]; stand(pt.tsuji[1] + e[1], pt.tsuji[2] + e[2]); go(0.1) end
local function wrong(): string for _, k in Yu.WAYS do if k ~= at.Way then return k end end return "" end
walk(wrong()); ok(at.Fork == 0 and me[2] == pt.choba[2], "間違えると帳場へ"); go(2); stand(pt.guchi[1], pt.guchi[2]); go(0.1); ok(me[2] == pt.tsuji[2] - 6, "帳場から廊下へ戻れない"); go(2)
walk(at.Way); ok(at.Fork == 1, "一つ目"); go(2); ok(Mobs.count == 1, "垢嘗め一体"); walk(at.Way); ok(at.Fork == 1, "敵がいるのに曲がれる")
stand(1, -142); ok(Mobs.may(first(), C.mobs.akaname.attacks[1]), "濡れた床で滑れない"); Ch.look("oke", 1, -142); ok(not Mobs.may(first(), C.mobs.akaname.attacks[1]) and Mobs.may(first(), C.mobs.akaname.attacks[2]), "桶を割っても滑る")
stand(0, -146); kill(); go(4); walk(at.Way); go(2); ok(at.Fork == 2 and Mobs.count == 2, "垢嘗め二体"); stand(0, -146); kill(); go(4); walk(at.Way); ok(Ch.step == "yudono" and me[2] == pt.yudono0[2], "大浴場へ")
Ch.look("kagami", -5, -102); ok(Ch.step == "yudono", "曇る前に鏡が読める"); Ch.look("sen1", 3, -101); Ch.look("sen1", 3, -101); go(6); ok(not at.Kumori, "栓一つで曇る"); Ch.look("sen2", 3, -98); go(6); ok(at.Kumori, "栓二つで曇らない"); Ch.look("kagami", -5, -102); ok(Ch.step == "tanuki", "化け狸へ")
-- 化け狸：茶釜が三つ。本物を斬ると、大きな隙
stand(0, -101); go(1); local m = first(); Mobs.damage(m.uid, 400); go(9)
local steam, real = 0, 0; for _, q in Mobs.live do if q.o.at.Yuge then steam += 1 else real += 1 end end
ok(steam == 2 and real == 1 and m.trick, "茶釜が三つにならない"); for id, q in Mobs.live do if q.o.at.Yuge then Mobs.damage(id, 50); break end end; ok(Mobs.count == 2 and m.trick, "偽物を斬ると、偽物だけ消える")
local h0 = m.hp; Mobs.damage(m.uid, 100); ok(Mobs.count == 1 and not m.trick and m.hp == h0 - 120, "本物を斬る"); go(1); ok(m.plan.clip == "kneel", "化けの皮がはがれない"); go(6)
Mobs.damage(m.uid, m.hp - m.max * 0.45); go(4); ok(told("k8_zeni"), "銭丸が呼ばない"); go(45); ok(Mobs.count >= 1 and #said > 0, "見つけられない時に止まる"); kill(); go(4); ok(told("k8_gomen") and Ch.step == "kyaku" and me[2] == pt.kyaku0[2], "降参して、客間へ")
for id in Mobs.live do ok(false, "茶釜が残る " .. id) end
Ch.look("wake:222222222", 0, -73); ok(told("k8_wake")[2] == 3 and Ch.step == "kyaku", "独り言の間違い"); go(1); Ch.look("wake:" .. right, 0, -73); go(4); ok(Ch.step == "futari" and (at.Nise == 1 or at.Nise == 2), "二人の綴"); ok(me[2] == pt.futari0[2], "綴の部屋へ移らない")
-- 雲外鏡：見抜くと割れて始まる。弱い技を返している所へ、溜め斬り
stand(0, -38); Ch.look("nise" .. at.Nise, 0, -38); go(0.5); m = first(); ok(m and m.o.at.Ware and m.hp < m.max * 0.7, "割れて始まらない")
local seen = {}; each = function() Ch.tick({ me }, T); if m.plan.attack and not m.dead then seen[m.def.attacks[m.plan.attack].echo] = true end end
Mobs.damage(m.uid, 1); go(8); ok(seen.karui and not seen.tame and not seen.ougi, "見せていない技を返す"); seen = {}; Mobs.damage(m.uid, 1, nil, true, nil, nil, true); go(8); ok(seen.ougi, "奥義を返さない")
Mobs.damage(m.uid, 1); local t = 0; repeat go(0.1); t += 1 until m.attacking and m.plan.clip == "e1" or t > 200; Mobs.damage(m.uid, 1, nil, true); ok(told("k8_hibi"), "溜め斬りで、ひびが入らない"); go(0.3); ok(m.plan.clip == "kneel", "鏡が崩れない")
each = function() Ch.tick({ me }, T) end; kill(); go(4); ok(Ch.step == "you" and me[2] == pt.you0[2], "陽子の部屋へ")
Ch.look("you", 0, -16); go(9); ok(Ch.step == "name", "名寄せへ")
local S = mods.Story[8]
for i, q in S.notes do ok(Ch.name({ 9, 9, 9 }) == 0 and at.Na == i, "間違いで進む"); local a = {}; for j, e in q.note do ok(e.ok >= 1 and e.ok <= #e.list, "答えの番号"); a[j] = e.ok end; ok(Ch.name(a) == 3, "正しい名で進まない") end
ok(Ch.step == "last" and me[2] == pt.oku0[2], "鵺の前へ"); go(2); ok(Ch.step == "last", "入った途端に鵺が出る")
-- 鵺：動きと名を合わせる。外すと、湯が光って雷
stand(0, 32); go(6); m = first(); ok(m and m.kind == "nue" and Ch.step == "boss", "鵺が現れない")
Mobs.damage(m.uid, 1e6); ok(m.hp > 0 and not m.over, "名を呼ぶ前に倒れる"); m.hp = m.max
local function calls(name: string) go(1.5); local k = 0; repeat go(0.05); k += 1 until m.attacking and m.plan.attack and m.def.attacks[m.plan.attack].soul and m.sign and (name == "" or m.sign == name) or k > 4000; ok(k <= 4000, "動きが出ない " .. name) end
calls(""); local other = m.sign == "mio" and "genji" or "mio"; local h1 = hurt; Ch.look("na:" .. other, 0, 28); ok(told("k8_hikari") and at.Hikari > T, "湯が光らない"); stand(0.4, 46); go(2); ok(hurt == h1, "畳の上で雷に当たる")
calls(""); other = m.sign == "mio" and "genji" or "mio"; stand(0, 35); Ch.look("na:" .. other, 0, 35); go(2); ok(hurt == h1 + 14, "湯の中で雷に当たらない")
for i, id in Yu.order do
	calls(id); Ch.look("na:" .. id, 0, 28); ok(told("k8_yobu")[3] == true and m.freed[id], "名を呼んでも離れない " .. id); go(0.5); ok(m.plan.clip == "kneel", "隙ができない")
	local again = 0; local was = each; each = function() was(); local a = m.plan.attack and m.def.attacks[m.plan.attack]; if a and a.soul and m.freed[a.soul] and T - m.plan.t0 < 0.2 then again += 1 end end; go(40); each = was; ok(again == 0, "離れた人の動きが、また出る " .. id)
end
ok(Mobs.call("nashi", 1) == "miss", "知らない名"); m.post = 0; Mobs.damage(m.uid, 1e6); ok(m.over and Ch.step == "purge", "倒れない")
Ch.look("koto2", 0, 28); Ch.look("koto1", 0, 28); ok(at.Kotoba == 2, "選んだ言葉"); Ch.purged(); ok(Mobs.count == 0, "還らない")
Ch.mend("rouka"); Ch.mend("futari"); ok(at.Nise > 0, "途中からの再開")
print("検査", n, "不合格", bad); if bad > 0 then pr.exit(1) end
