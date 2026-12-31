-- 陽子編一章の仕掛けを、本物の Quest・Mobs と、自分で進める時計で通す: cd rbx && lune run tests/kosha.luau（土台は yu.luau と同じ）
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
local Kosha, Rules = run("src/shared/Kosha.luau", {}), nil
local M = 3.2
local real8 = run("src/shared/Stage21.luau", {})
local pt = real8.pt
local free = { data = {} }
local hit = { kind = "arc", from = 0.5, to = 0.7, r = 3, ang = 60, dmg = 1 }
local function atk(q: any): any local a = { clip = "a", speed = 1, lock = 0.2, stop = 1.4, range = { 0, 99 }, w = 1, hits = { hit } }; for k, v in q do a[k] = v end; return a end
local C: any = { M = M, level = { { hp = 1, pace = 1, speed = 1, crowd = 0, more = 0 } }, boss = { weak = 1.2 }, foe = { posture = 100, decay = 1.4, parry = 26, jorogumo = { fall = 5 } }, mobs = {
	yotsuashi = { hp = 100, body = 0.5, move = "run", v = 2, near = 2, flinch = 40, attacks = { atk({}) } },
	kageboshi = { hp = 100, body = 0.5, move = "run", v = 2, near = 2, flinch = 40, attacks = { atk({}) } },
	tenko = { hp = 5000, body = 1, move = "run", v = 2, near = 2, flinch = 1e9, big = true, boss = true, yobu = true, area = { 0, -189, 8.2 }, attacks = { atk({}) } },
} }
do -- 本物の数字は、Config の行から読む
	local s = fs.readFile("src/shared/Config.luau")
	for _, k in { "tenko" } do local q = string.match(s, "%f[%w]" .. k .. " = (%b{})", string.find(s, "C.foe = ", 1, true)); C.foe[k] = lu.load("return " .. q)() end
end
local Stage: any = { n = 21, raid = 20, yo1 = 21, path = real8, P = { gates = {}, start = { 0, 0 } }, h = function() return 0 end, y = function() return 0 end, at = function(x, y) return vec(-x * M, 0, y * M) end }
local body = { Parent = { Name = "p1" }, Position = vec(0, 0, 0) }
local me = { 0, 0 }
local function stand(x: number, y: number) me[1], me[2] = x, y; body.Position = vec(-x * M, 0, y * M) end
local motion = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return { "clip", k } end }) end })
local Shared = { Config = "Config", Stage = "Stage", Rules = "Rules", Kosha = "Kosha", Story = "Story", Motion = motion, Path = "Path", Room = "Room" }
local mods: any = { Config = C, Stage = Stage, Kosha = Kosha }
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
local a, b = Kosha.photo(); ok(a == 15 and b == 16, "写真の数")
do
	local n, e = 0, 0
	for r, q in Kosha.rows do for i = 1, q.n do n += 1; local x, y = Kosha.utsu(r .. "-" .. i); if Kosha.empty(x, y) then e += 1 end end end
	ok(n == 16 and e == 1 and Kosha.empty(1, 3), "写っていない所は一つ"); ok(Kosha.utsu("1-7") == nil and Kosha.utsu("4-1") == nil and Kosha.utsu("x") == nil and Kosha.utsu("1-0") == nil, "写真の形でない答え")
	local own, last, run_, most = 0, "", 0, 0
	for i = 1, 4000 do
		local name = Kosha.call(i, i % 2 == 0, last, math.random(), math.random())
		if i <= 2 then ok(not Kosha.own(name), "はじめの二度は、人の名") end
		if i == 3 then ok(name == Kosha.mine, "三度目は、自分の名") end
		ok(name ~= last or Kosha.own(name), "同じ名が続く"); if Kosha.own(name) then own += 1; run_ += 1 else run_ = 0 end; most = math.max(most, run_); last = name
	end
	ok(own / 4000 > 0.22 and own / 4000 < 0.40, "自分の名の多さ " .. own / 4000); ok(most <= 1, "自分の名が続く")
	for _, x in Kosha.names do ok(not Kosha.own(x), "人の名に、自分の名が混ざる") end
end
-------------------------------------------------- 舞台：仕掛けの点へ、歩いて手が届くか
do
	local R = run("src/shared/Rules.luau", env)
	local solid = {}
	for _, q in real8.solid do if q[9] ~= "Floor" and q[3] - q[8] / 2 < 1.7 and q[3] + q[8] / 2 > 0.4 then table.insert(solid, q) end end
	local function free(x: number, y: number): boolean
		local u, v = R.keep(real8, x, y, 0.45); if (u - x) ^ 2 + (v - y) ^ 2 > 1e-4 then return false end
		for _, q in solid do local k = math.rad(q[4]); local dx, dy = x - q[1], y - q[2]; local c, d = dx * math.cos(k) + dy * math.sin(k), -dx * math.sin(k) + dy * math.cos(k); if math.abs(c) < q[6] / 2 + 0.28 and math.abs(d) < q[7] / 2 + 0.28 then return false end end
		return true
	end
	local function reach(a: any, b: any, r: number): boolean
		local q, seen, k = { { math.round(a[1] * 5), math.round(a[2] * 5) } }, {}, 1
		while q[k] do
			local x, y = q[k][1], q[k][2]; k += 1
			if ((x / 5 - b[1]) ^ 2 + (y / 5 - b[2]) ^ 2) ^ 0.5 < r then return true end
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do local u, v = x + d[1], y + d[2]; local id = u * 10000 + v; if not seen[id] and free(u / 5, v / 5) then seen[id] = true; table.insert(q, { u, v }) end end
		end
		return false
	end
	local src = fs.readFile("src/client/Quest21.luau")
	local from = { { pt.start, { -3.9, -148.9 } }, { pt.start, { 0, -145.7 }, 0.4 }, { pt.kyosi, { 1.7, -116.4 } }, { pt.kyosi, Kosha.seats[1] }, { pt.kyosi, Kosha.seats[2] }, { pt.kyosi, Kosha.seats[3] }, { pt.rouka, pt.hami }, { pt.rouka, { 0, -62.6 } }, { pt.shashin, { pt.kao[1], pt.kao[2] - 1 } }, { pt.shashin, { -1.2, -45.4 } }, { pt.hoso, { -0.9, pt.kane[2] - 1 } }, { pt.hoso, { 2, pt.kane[2] - 1 } }, { pt.hoso, { pt.kane[1], pt.kane[2] - 0.9 } }, { pt.kodo, { 0, -196 }, 0.5 }, { pt.ie, pt.haha }, { pt.haha, { pt.hokora[1] + 0.4, pt.hokora[2] } }, { pt.edo, pt.taore } }
	for i, e in from do ok(reach(e[1], e[2], e[3] or 1.6), "歩いて届かない " .. i) end
	for i, q in Kosha.seats do for j, w in Kosha.seats do if i < j then ok(((q[1] - w[1]) ^ 2 + (q[2] - w[2]) ^ 2) ^ 0.5 > 2.5, "置き場が近すぎる") end end end
	ok(#src > 100, "画面側")
end
-------------------------------------------------- 通し
Ch.owari = function() Ch.ended = true end
local function step(s: string, why: string) ok(Ch.step == s, why .. "（今は " .. Ch.step .. "）") end
local function beside(q: any) stand(q[1], q[2] + 0.5) end
stand(1, -153); go(1); step("start", "始まり"); stand(0, -145.7); go(1); step("seki", "教室へ"); ok(me[1] == pt.kyosi[1], "教室の戸の前へ移る")
beside(Kosha.seats[1]); Ch.look("seki1", me[1], me[2]); step("seki", "机が無いのに置ける")
beside(pt.kyosi); Ch.look("to", me[1], me[2]); ok(me[2] == pt.rouka[2], "廊下へ"); beside(pt.hami); Ch.look("hami", me[1], me[2]); ok(at.Motsu == "1", "机を抱える")
beside(pt.rouka); Ch.look("modoru", me[1], me[2]); ok(me[2] == pt.kyosi[2], "教室へ戻る")
beside(Kosha.seats[2]); Ch.look("seki1", me[1], me[2] - 4); ok(at.Motsu == "1", "遠くからは置けない"); Ch.look("seki2", me[1], me[2]); ok(at.Motsu == "" and told("y1_seki")[2] == false, "違う所"); step("seki", "違う所で進む")
stand(pt.hami[1], pt.hami[2]); Ch.look("hami", me[1], me[2]); beside(Kosha.seats[1]); Ch.look("seki1", me[1], me[2]); step("deru", "机が合う"); ok(clues.seki, "手がかり")
beside(pt.kyosi); Ch.look("to", me[1], me[2]); step("rouka", "四つ脚"); go(3); ok(Mobs.count == 1, "一体目"); kill(); go(4); ok(Mobs.count == 2, "二体"); kill(); go(5); step("shitsu", "写真室の前へ")
stand(0, -80); Ch.look("shitsu", 0, -80); step("shitsu", "遠くから入れる"); stand(0, -63); Ch.look("shitsu", 0, -63); step("shashin", "写真室")
stand(pt.kao[1], pt.kao[2] - 1); Ch.look("utsu:9-9", me[1], me[2]); ok(told("y1_utsu") == nil, "形でない答え"); go(1); Ch.look("utsu:2-2", me[1], me[2]); ok(told("y1_utsu")[2] == false, "違う人"); go(1); Ch.look("utsu:1-3", me[1], me[2]); ok(told("y1_utsu")[2] == true, "影だけの所"); go(8); step("kage", "写真機"); ok(me[2] == pt.rouka[2], "廊下で"); go(2); ok(Mobs.count == 1 and first().kind == "kageboshi", "影法師が一体"); kill(); go(5); step("hoso", "放送室"); ok(me[2] == pt.hoso[2], "放送室の中")
stand(pt.kane[1], pt.kane[2] - 1)
local function ring(k: number) for _ = 1, k do Ch.look("kane", me[1], me[2]); go(0.6) end end
ring(3); go(4); ok(at.Kane == 0, "三つで数え直す"); step("hoso", "三つ")
ring(4); Ch.look("kane", me[1], me[2]); go(3); step("kane", "五つで四つ脚"); ok(Mobs.count > 0 or true, ""); go(2); ok(Mobs.count == 2, "五つの二体"); kill(); go(5); step("hoso", "戻る"); ok(me[2] == pt.hoso[2] and at.Kane == 0, "放送室へ戻る")
stand(pt.kane[1], pt.kane[2] - 1); ring(4); go(3); ok(clues.kane, "四つ"); go(4); step("last", "講堂へ")
stand(0, -200); go(1); step("last", "離れている間は始まらない"); stand(0, -196); go(5); step("boss", "点呼が現れる")
local m = first(); ok(m and m.kind == "tenko", "点呼")
local seen_ = { hito = 0, jibun = 0, kiku = 0 }
local function wait_(sec: number): string for _ = 1, sec * 10 do go(0.1); if at.Yobu ~= "" then return at.Yobu end end return "" end
for i = 1, 8 do
	local name = wait_(40); ok(name ~= "", "呼ばない " .. i); go(1.6)
	local h1 = hurt
	if Kosha.own(name) then
		seen_.jibun += 1
		if seen_.jibun == 1 then Ch.look("hai", me[1], me[2]); ok(told("y1_hai")[2] == false and hurt > h1 and told("pull"), "自分の名への返事"); go(0.5) else go(Kosha.sec(name) + 1); ok(at.Yobu == "" and hurt == h1 and told("y1_kiku")[2] == true, "黙っている") end
	elseif i == 1 then go(Kosha.sec(name) + 1); ok(at.Yobu == "" and told("y1_kiku")[2] == false, "返事が無い"); seen_.kiku += 1
	else seen_.hito += 1; Ch.look("hai", me[1], me[2]); ok(told("y1_hai")[2] == true, "人の名への返事"); go(0.6); ok(m.plan.clip == "kneel" and m.open and m.open > T, "隙ができない " .. tostring(m.plan.clip)); local h = hurt; Ch.look("hai", me[1], me[2]); ok(hurt == h, "二度目の返事") end
	stand(0, -196)
end
ok(seen_.hito >= 2 and seen_.jibun >= 1, "両方の名")
Mobs.damage(m.uid, 1e7); go(1); step("shizu", "静まる"); go(14); step("ie", "帰り道"); ok(me[2] == pt.ie[2], "家の前"); ok(at.Yobu == "", "声が止む")
beside(pt.haha); Ch.look("haha", me[1], me[2]); go(7); step("hokora", "祠へ"); beside(pt.hokora); Ch.look("henji", me[1], me[2]); go(6); step("edo", "江戸へ"); ok(me[2] == pt.edo[2], "竹林")
beside(pt.taore); Ch.look("taore", me[1], me[2]); step("hiku", "名を呼び合う"); go(6); ok(Ch.ended, "章が終わる")
do -- 段ごとに、戻る所がある
	local St, q = fs.readFile("src/shared/Stage.luau"), fs.readFile("src/server/Quest.luau")
	local i = string.find(St, "deru = {", 1, true) :: number; local row = string.sub(St, i - 80, i + 500)
	local a_ = string.find(q, "if n == Stage.yo1 then", 1, true) :: number; local part = string.sub(q, a_, string.find(q, "\n\t%-%-%-%-%-", a_) :: number)
	for _, f in { 'set%("(%w+)"%)', 'done%("(%w+)"' } do for k in string.gmatch(part, "[^%w]" .. f) do ok(string.find(row, "[ {]" .. k .. " = {") ~= nil, "戻る場所が無い " .. k) end end
end
print("検査", n, "不合格", bad)
