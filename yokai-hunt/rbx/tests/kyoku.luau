-- 陽子編三章の仕掛けを、本物の Quest・Mobs と、自分で進める時計で通す: cd rbx && lune run tests/kyoku.luau（土台は yu.luau と同じ）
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
local K = run("src/shared/Kyoku.luau", {})
local M = 3.2
local real8 = run("src/shared/Stage24.luau", {})
local pt = real8.pt
local free = { data = {} }
local hit = { kind = "arc", from = 0.5, to = 0.7, r = 3, ang = 60, dmg = 1 }
local function atk(q: any): any local a = { clip = "a", speed = 1, lock = 0.2, stop = 1.4, range = { 0, 99 }, w = 1, hits = { hit } }; for k, v in q do a[k] = v end; return a end
local C: any = { M = M, level = { { hp = 1, pace = 1, speed = 1, crowd = 0, more = 0 } }, boss = { weak = 1.2 }, foe = { posture = 100, decay = 1.4, parry = 26, jorogumo = { fall = 5 } }, mobs = {
} }
do -- 本物の数字は、Config の行から読む
	local s = fs.readFile("src/shared/Config.luau")
	for _, k in { "yotsuashi", "kageboshi", "onpumushi", "onpuren", "yopiano" } do local q = string.match(s, "\n\t" .. k .. " = (%b{})"); C.mobs[k] = lu.load("return " .. q)() end
end
local Stage: any = { n = 24, raid = 20, yo1 = 21, yo2 = 23, yo3 = 24, path = real8, P = { gates = {}, start = { 0, 0 } }, h = function() return 0 end, y = function() return 0 end, at = function(x, y) return vec(-x * M, 0, y * M) end }
local body = { Parent = { Name = "p1" }, Position = vec(0, 0, 0) }
local me = { 0, 0 }
local function stand(x: number, y: number) me[1], me[2] = x, y; body.Position = vec(-x * M, 0, y * M) end
local motion = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return { "clip", k } end }) end })
local Shared = { Config = "Config", Stage = "Stage", Rules = "Rules", Kyoku = "Kyoku", Kosha = "Kosha", Story = "Story", Motion = motion, Path = "Path", Room = "Room" }
local mods: any = { Config = C, Stage = Stage, Kyoku = K }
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
local function unused(): any for _, m in Mobs.live do if not m.def.still then return m end end return nil end
local function kill() for id, m in Mobs.live do if not m.def.still then Mobs.damage(id, 1e6) end end end
-------------------------------------------------- 決まり
ok(#pt.ret == #K.RET, "段の数"); for i, q in K.RET do ok(math.abs(q - pt.ret[i]) < 1e-6, "段の場所が、舞台と同じ") end
for s = 1, 200 do
	local fu = K.kaku(math.random); ok(#fu == 11 and string.sub(fu, 6, 6) == ",", "譜面の形")
	for r = 1, 10 do
		local m = K.maru(fu, r); ok(m >= 1 and m <= 5, "列"); if r ~= 1 and r ~= 6 then local w = K.maru(fu, r - 1); ok(w ~= m and math.abs(w - m) <= 2, "隣の段は、二列まで") end
		ok(K.fumu(fu, K.x(m), K.RET[r]) == 1, "合っている板"); for i = 1, 5 do if i ~= m then ok(K.fumu(fu, K.x(i), K.RET[r]) == -1, "ちがう板") end end
		ok(K.fumu(fu, 0, K.RET[r] + 1.0) == 0, "板の間は、どこを歩いてもよい")
	end
end
for a = 0, 0.99, 0.01 do ok(K.maru(K.kaku(function() return a end), 1) >= 1, "端の数") end
for h = 1, 3 do
	local same = 0; for i = 1, 3 do if K.haku(i, h) == K.BAN then same += 1; ok(i == h, "合う箱") else ok(math.abs(K.haku(i, h) / K.BAN - 1) > 0.4, "目で見て分かる差") end end; ok(same == 1, "合う箱は一つ")
	for i = 1, 3 do local t = ""; for j = 1, 3 do t ..= j == i and "0" or "1" end; ok(K.nokori(t, h) == (i == h and 1 or -1), "残した箱") end
	ok(K.nokori("000", h) == 0 and K.nokori("100", h) == 0 and K.nokori("111", h) == -1, "まだ・全部止めた")
end
do local s = {}; for _, k in K.JUN do s[k] = true end; ok(#s == 5, "五つとも弾く"); for i = 2, 5 do ok(K.fukasa[K.JUN[i - 1]] - K.fukasa[K.JUN[i]] > 0.15, "深さの差") end; for i = 1, 5 do ok(K.UTA[i][1] == K.JUN[i], "子守唄の初めの五つ") end end
ok(K.susumu(0, 3) == 1 and K.susumu(2, 1) == 0 and K.susumu(3, 3) == 1, "鍵の数え")
-------------------------------------------------- 通し
Ch.owari = function() Ch.ended = true end
local function step(s: string, why: string) ok(Ch.step == s, why .. "（今は " .. Ch.step .. "）") end
local function pick(k: string): any for _, m in Mobs.live do if m.kind == k then return m end end return nil end
local function line(): { any } -- 先頭から順に
	local l = {}; for _, m in Mobs.live do if m.def.retsu then table.insert(l, m) end end; table.sort(l, function(a, b) return a.uid < b.uid end); return l
end
go(2); step("start", "始まり"); stand(0, 200); Ch.look("watatta", 0, 200); step("start", "渡る前"); stand(0, 230); Ch.look("watatta", 0, 230); step("rouka", "渡った"); ok(me[2] == pt.rouka[2], "廊下の端へ")
go(3.5); do
	local l = line(); ok(#l == 3, "一組目 " .. #l); ok(l[1].lead == nil and l[2].lead == l[1] and l[3].lead == l[2], "一列につながる")
	go(4); Mobs.damage(l[1].uid, 1e6); ok(told("y3_tsumazuku") ~= nil and l[2].react and l[3].react and l[3].open > T, "後ろが、みなつまずく"); ok(l[2].lead == nil, "二匹目が、先頭になる")
	table.clear(said); Mobs.damage(l[3].uid, 1e6); ok(told("y3_tsumazuku") == nil, "最後の一匹では、崩れない"); kill()
	go(5); l = line(); ok(#l == 4, "二組目"); ok(l[1].lead == nil, "前の組とは、つながらない"); kill(); go(5); ok(pick("yotsuashi") ~= nil, "三組目"); kill(); go(4)
end
step("hikae", "控えの間"); ok(me[2] == pt.hikae[2], "控えの間へ")
do
	local h = at.Hyo; local function hako(i) go(0.6); stand(pt["hako" .. i][1], pt["hako" .. i][2] - 1); Ch.look("hako" .. i, me[1], me[2]) end
	Ch.look("hako1", 0, -106); ok(at.Tome == "000", "遠くからは"); stand(pt.ban[1] + 1, pt.ban[2]); Ch.look("ban", me[1], me[2]); ok(clues.ban, "盤")
	local keep = h % 3 + 1; for i = 1, 3 do if i ~= keep then hako(i) end end; go(2); ok(told("y3_chigau") ~= nil and at.Tome == "000" and not at.Do, "ちがう箱なら、また動き出す")
	hako(h); hako(h); ok(at.Tome == "000", "動かし直せる"); for i = 1, 3 do if i ~= h then hako(i) end end; ok(at.Do == true and told("y3_hiraku"), "戸が止まる"); go(4); step("oomushi", "大きな音符の虫")
end
go(4); do
	local l = line(); ok(#l == 7, "七匹 " .. #l); for i = 2, 7 do ok(l[i].lead == l[i - 1], "一本につながる") end
	table.clear(said); Mobs.damage(l[7].uid, 1e6); ok(told("y3_futatsu") == nil and told("y3_tsumazuku") == nil, "しっぽから祓う"); Mobs.damage(l[1].uid, 1e6); ok(told("y3_futatsu") == nil and told("y3_tsumazuku"), "頭から祓うと、つまずく")
	go(0.2); Mobs.damage(l[4].uid, 1e6); ok(told("y3_futatsu") ~= nil and l[5].lead == nil and l[5].rage and l[2].rage, "真ん中は、二つに分かれて怒る"); kill(); go(4)
end
step("piano", "音楽室"); ok(me[2] == pt.ongaku[2], "音楽室へ"); stand(0, pt.piano[2] - 1); Ch.look("gakufu", me[1], me[2]); Ch.look("hiita", me[1], me[2]); step("last", "弾けた"); go(9); step("boss", "夜鳴き")
do
	local m = pick("yopiano"); ok(m ~= nil, "夜鳴き"); go(4.2)
	local function fumu(i: number) local q = pt["kagi" .. i]; stand(0, -61); go(0.1); stand(q[1], q[2]); go(0.1) end
	fumu(3); ok(at.Uta == 1, "一つ目 " .. tostring(at.Uta)); go(1); ok(at.Uta == 1, "乗ったままでは、増えない"); fumu(3); ok(at.Uta == 1, "同じ鍵は、数えない"); fumu(1); ok(at.Uta == 1, "ちがう鍵を走りぬけても、戻らない"); fumu(1); go(0.6); ok(at.Uta == 0 and told("y3_kagi")[3] == false, "ちがう鍵で、初めから")
	fumu(3); fumu(5); fumu(4); ok(at.Kai == 1 and told("y3_uta") and m.open > T + 5 and m.plan.clip == "uta", "三つで、唄が流れる " .. tostring(m.plan.clip)); fumu(3); ok(at.Uta == 0, "唄の間は、数えない")
	go(8); m.hp = m.max * 0.45; go(0.1); ok(at.Togire and at.Uta == 2 and m.rage and told("y3_togire"), "半分で、途切れる"); fumu(1); ok(at.Uta == 2, "途切れた所より前へは、戻らない")
	fumu(4); fumu(2); fumu(1); ok(at.Kai == 3 and at.Togire == false and m.open > T + 5, "続きを踏む"); go(9)
	for _, i in { 3, 5, 4, 2 } do fumu(i) end; ok(at.Kai == 3, "四つでは、足りない"); fumu(1); ok(at.Kai == 4, "五つで、また流れる")
	Mobs.damage(m.uid, 1e7); go(0.5); step("kotae", "最後の一節の手前"); ok(told("y3_tomaru"), "止まる"); Ch.look("tojiru", 0, -61); Ch.look("utau", 0, -61); ok(at.Kotae == 2, "選ぶのは一度"); go(9); ok(m.dead, "静まる"); step("kami", "古い紙")
end
stand(pt.dan[1], pt.dan[2] - 1); Ch.look("kami", me[1], me[2]); go(3); step("kaeri", "奥の廊下"); ok(me[2] == pt.rend[2], "廊下へ戻る"); Ch.look("sho", 0, -127); step("kaeri", "遠くからは"); stand(pt.sho[1], pt.sho[2]); Ch.look("sho", me[1], me[2]); step("hiku", "電話"); go(6); ok(Ch.ended, "章の終わり")
do -- 段ごとに、戻る所がある
	local St, q = fs.readFile("src/shared/Stage.luau"), fs.readFile("src/server/Quest.luau")
	local i = string.find(St, "hikae = { 0, -105.2 }", 1, true) :: number; local row = string.sub(St, i - 80, i + 400)
	local a_ = string.find(q, "if n == Stage.yo3 then", 1, true) :: number; local part, seen = string.sub(q, a_, string.find(q, "\n\t%-%-%-%-%-", a_) :: number), 0
	for _, f in { 'set%("(%w+)"%)', 'done%("(%w+)"' } do for k in string.gmatch(part, "[^%w]" .. f) do seen += 1; ok(string.find(row, "[ {]" .. k .. " = {") ~= nil, "戻る場所が無い " .. k) end end; ok(seen > 6, "段を読めていない")
end
do -- 倒れて戻る場所が、壁や小屋の中になっていないか
	local fs = require("@lune/fs")
	local St, S23 = fs.readFile("src/shared/Stage.luau"), fs.readFile("src/shared/Stage24.luau")
	local i = string.find(St, "start = { 0, 191.4 }", 1, true) :: number; local row = string.sub(St, i, string.find(St, "gates", i, true) :: number)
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
	ok(seen >= 11 and walls > 100, "戻る場所の数 " .. seen .. " " .. walls)
end
Ch.mend("last"); Ch.step = "last"; go(5.5); ok(Ch.step == "boss", "倒れて戻っても、また立ち上がる")
print("検査", n, "不合格", bad)
