-- lune run tests/run.luau  （rbx フォルダで）
local fs, luau, roblox, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde"), require("@lune/process")
local V, CF = roblox.Vector3, roblox.CFrame
local env = { Vector3 = V, CFrame = CF }
local function load(p: string): any return luau.load(luau.compile(fs.readFile(p)), { debugName = p, environment = env, injectGlobals = true })() end
local bad, n = 0, 0
local function ok(v: boolean, msg: string) n += 1; if not v then bad += 1; print("  ✗", msg) end end
-- 全部のファイルが文法どおりか
local function walk(d: string) for _, f in fs.readDir(d) do local p = d .. "/" .. f; if fs.isDir(p) then if f ~= "Motion" then walk(p) end elseif string.find(f, "%.luau$") then local s, e = pcall(luau.compile, fs.readFile(p)); ok(s, p .. " " .. tostring(e)) end end end
walk("src")
local C, R, L = load("src/shared/Config.luau"), load("src/shared/Rules.luau"), load("src/shared/MotionLib.luau")
local M = C.M
local oni = {}
for _, k in { "idle", "walk", "sweep", "backhand", "slam", "stomp", "charge", "roar", "stagger", "kneel", "release" } do oni[k] = load("src/shared/Motion/oni/" .. k .. ".luau") end
-- 動きの読み出し：四元数は長さ1、輪の動きは端がつながる
for who, list in { hero = { "idle", "walk", "run", "guard", "slash1", "heavy", "dodge", "down" }, oni = { "idle", "walk", "slam", "charge" } } do
	local names = #load("src/shared/Motion/" .. who .. "/init.luau").names
	for _, k in list do
		local m = load("src/shared/Motion/" .. who .. "/" .. k .. ".luau")
		local b = L.decode(m.data)
		ok(buffer.len(b) >= m.n * names * 14 and buffer.len(b) < m.n * names * 14 + 4, who .. k .. " 長さ")
		for _, f in { 0, 0.5, m.n - 1, m.n - 0.5 } do for i = 1, names do local x, y, z, a, c, d, w = L.read(b, names, m.n, m.loop, f, i); ok(math.abs(a * a + c * c + d * d + w * w - 1) < 1e-6 and math.abs(x) < 8 and y > -1.2 and y < 6.2, who .. k .. i) end end
	end
end
-- 刃の表と、骨の動きが同じ場所を指すか
for _, k in { "sweep", "slam", "backhand" } do
	local m, bl = oni[k], load("src/shared/Motion/oni/" .. k .. "_blade.luau")
	local names = load("src/shared/Motion/oni/init.luau").names
	local b = L.decode(m.data)
	local wi = table.find(names, "Weapon")
	local worst = 0
	for _, e in { 0.2, 0.9, 1.0, 1.15, 1.3 } do
		local f = math.floor(e * 30)
		local x, y, z, a, c, d, w = L.read(b, #names, m.n, false, f, wi)
		local rx, rz = R.root(m, f / 30)
		local tip = CF.new(x + rx, y, z + rz, a, c, d, w) * V.new(0, (bl[f + 1][5] and 612 * 0.0040229885 * 0 or 0) + 1, 0)
		local x1, y1, z1, x2, y2, z2 = R.blade(bl, f / 30)
		local dir = (V.new(x2 - x1, y2 - y1, z2 - z1)).Unit
		worst = math.max(worst, (tip - V.new(x + rx, y, z + rz) - dir).Magnitude)
	end
	ok(worst < 0.01, k .. " の刃の向き " .. worst)
end
-- 線分の距離：総当たりと比べる
math.randomseed(5)
local r = function() return math.random() * 4 - 2 end
for _ = 1, 60 do
	local a, b, c, d = V.new(r(), r(), r()), V.new(r(), r(), r()), V.new(r(), r(), r()), V.new(r(), r(), r())
	local best = 1e9
	for i = 0, 60 do for j = 0, 60 do best = math.min(best, (a + (b - a) * (i / 60) - (c + (d - c) * (j / 60))).Magnitude) end end
	local got = R.segDist(a, b, c, d)
	ok(got <= best + 1e-4 and got > best - 0.05, "線分 " .. got .. " " .. best)
end
-- 立ち位置ごとに、攻撃が見た目どおり当たるか（正面・背後・遠く）
local BIG = C.boss.size
local function hits(clip: string, dist: number, ang: number, late: number?): boolean
	local a = C.attacks[clip]
	local p = { x = 0, z = 0, yaw0 = 0, yaw1 = 0, lock = a.lock, t0 = 0, s = 1, clip = a.clip, rage = false, k = BIG }
	local px, pz = -math.sin(ang) * dist, -math.cos(ang) * dist
	local bl = (clip == "sweep" or clip == "slam" or clip == "backhand") and load("src/shared/Motion/oni/" .. clip .. "_blade.luau")
	for _, h in a.hits do
		if h.rage then continue end
		for e = 0, h.to, 0.008 do
			-- 鬼の体に押されて下がる（ゲームの control と同じ）
			local bx, bz = R.pose(p, e, oni[a.clip], 1)
			local vx, vz = px - bx, pz - bz
			local d = math.sqrt(vx * vx + vz * vz)
			if d < C.boss.body and d > 0.01 then px, pz = bx + vx / d * C.boss.body, bz + vz / d * C.boss.body end
			if e < h.from then continue end
			if h.kind == "club" then
				local x1, y1, z1, x2, y2, z2 = R.blade(bl, e, a)
				if R.segDist(V.new(x1, y1, z1) * BIG, V.new(x2, y2, z2) * BIG, V.new(px, 0.25, pz), V.new(px, 1.45, pz)) < 0.28 + 0.2 * BIG then return true end
			else
				local x, z = R.pose(p, e, oni[a.clip], 1)
				if h.kind == "circle" then local _, _, _, x2, _, z2 = R.blade(bl, 1.31, a); x, z = x2 * BIG, z2 * BIG end
				if R.areaHit(h, e, px - x, pz - z, 0) then return true end
			end
		end
	end
	return false
end
for _, k in { "sweep", "backhand", "slam", "stomp" } do
	local s = {}
	for _, d in { 1.8, 2.5, 3.5, 5, 6.5, 8, 10, 12 } do local q = ""; for _, a in { 0, 45, -45, 90, -90, 180 } do q ..= hits(k, d, math.rad(a)) and "●" or "・" end; table.insert(s, d .. "m " .. q) end
	print(k, "(正面,左45,右45,左90,右90,背後)", table.concat(s, "  "))
end
local K = BIG / 2.2 -- 間合いは、体の大きさと一緒に広がる
ok(hits("sweep", 7.4 * K, 0) and hits("sweep", 7.4 * K, math.rad(45)) and hits("backhand", 6.3 * K, 0) and hits("slam", 6.5 * K, 0) and hits("slam", 10, 0) and hits("stomp", 2, 0), "金棒が届く所に当たる")
ok(not hits("sweep", 1.9, 0), "懐に入れば横振りは避けられる（その分、踏み鳴らしが来る）")
ok(not hits("slam", 4 * K, math.pi) and not hits("sweep", 11 * K, 0) and not hits("stomp", 9.5 * K, 0), "安全な所がある")
-- 向き直しても、位置と向きが飛ばないか（Main.server の attack と同じ計算）
for _, k in { "sweep", "slam", "stomp" } do
	local a = C.attacks[k]
	local p = { x = 3, z = -2, yaw0 = 0.4, yaw1 = 1.2, lock = a.lock, t0 = 0, s = 1.16, clip = a.clip }
	local t = a.lock * 0.62 / p.s
	local x0, z0, y0, e = R.pose(p, t, oni[a.clip], M)
	local q = table.clone(p)
	q.yaw1 = y0 + 0.75
	local u = e / a.lock; u = u * u * (3 - 2 * u)
	q.yaw0 = q.yaw1 - 0.75 / math.max(0.05, 1 - u)
	local rx, rz = R.root(oni[a.clip], e)
	local c, s = math.cos(q.yaw1), math.sin(q.yaw1)
	q.x, q.z = x0 - (rx * c + rz * s) * M, z0 - (-rx * s + rz * c) * M
	local x1, z1, y1 = R.pose(q, t, oni[a.clip], M)
	ok(math.abs(x1 - x0) + math.abs(z1 - z0) + math.abs(R.wrap(y1 - y0)) < 1e-3, k .. " 向き直しの連続")
	ok(math.abs(R.wrap(({ R.pose(q, a.lock / q.s, oni[a.clip], M) })[3] - q.yaw1)) < 1e-3, k .. " 振る時には向き終わる")
end
-- 見切りの受付
ok(R.guard(0.05, 0.2, 0.45) == "parry" and R.guard(0.3, 0.2, 0.45) == "block" and R.guard(0.6, 0.2, 0.45) == "none" and R.guard(-1, 0.2, 0.45) == "none", "見切り")
-- 選ぶ手：距離に合わない手を選ばない。家の近くでは金棒を振らない
local seen = {}
for i = 1, 4000 do
	local d = math.random() * 14
	local k = R.choose({ d = d, rage = i % 2 == 0, last = "sweep", roll = math.random(), stare = 0 })
	seen[k] = (seen[k] or 0) + 1
	local g = C.attacks[k] and C.attacks[k].range
	ok(k == "approach" or (g ~= nil and d <= g[2] + 0.2), k .. " " .. d)
	local h = R.choose({ d = d, nearHouse = true, stare = math.random() * 6, roll = math.random() })
	ok(h ~= "sweep" and h ~= "slam" and h ~= "charge", "家")
end
ok(seen.sweep and seen.slam and seen.stomp and seen.charge and seen.approach, "全部の手が出る")
-- 倒すまでの太刀数の目安
local hp, cnt = R.bossHp(C, 1), 0
while hp > 0 do for _, k in { "slash1", "slash2", "slash3" } do hp -= R.damage(C, C.slash[k].dmg, false, false); cnt += 1 end end
print("一人で、三連の太刀", cnt, "振りぶん。四人の体力", R.bossHp(C, 4))
-- 画面側の部品は端末に少しずつ届く。待たずに使うと、実機だけで止まる
for _, f in fs.readDir("src/client") do ok(not string.find(fs.readFile("src/client/" .. f), "script%.Parent%.%a"), f .. " は隣の部品を WaitForChild で待つ") end

-- 奥義の恵み：どの刀にもあり、四章までの刀は二つまで。課金の刀だけの物は、同じ能力のふつうの物より強い
do
	local src = string.gsub(fs.readFile("src/shared/Buff.luau"), "%-%-!strict", "")
	local B = require("@lune/luau").load(src, { environment = { workspace = { GetServerTimeNow = function() return 100 end } } })()
	local swords = fs.readFile("src/shared/Forge.luau")
	for id in string.gmatch(string.match(swords, "F%.swordOrder = (%b{})") :: string, "\"(%w+)\"") do
		local l = B.blade[id]
		ok(l ~= nil and #l >= 1 and #l <= ((id == "kyubi" or id == "hatsuhi" or id == "guren" or id == "hyoka" or id == "wadachi" or id == "muen" or id == "shirasawari" or id == "yugane" or id == "jusanya" or id == "meigen" or id == "mukaebi") and 3 or 2), id .. " のバフの数")
		for _, k in l or {} do ok(B.of[k] ~= nil and (B.of[k].icon > 15) == (id == "kyubi" or id == "guren"), id .. " のバフ " .. k) end
	end
	for _, k in { "atk", "speed", "foot", "regen" } do
		local free, paid = 0, 0
		for _, d in B.of do if d[k] then if d.icon > 15 then paid = math.max(paid, d[k]) else free = math.max(free, d[k]) end end end
		ok(paid > free, "課金の刀のバフが強い " .. k)
	end
	local at = {}
	local p = { GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end }
	B.give(p, "kyubi"); B.give(p, "yakusoku")
	local q = B.sum(p)
	ok(#B.live(p) == 3 and q.atk == 1.3 and q.speed == 1.2 and q.steady == false, "重なっても三つまで。課金の物が残る")
	at.Buffs = "atk:99,guard:130"; ok(#B.live(p) == 1 and B.sum(p).guard == 0.8 and B.sum(p).atk == 1, "時間が過ぎた物は効かない")
	at.Buffs = nil; ok(B.sum(p) == nil, "何も無い時")
end

-- 催しの討伐：一章を終えた人だけが出られる
do
	local src = string.gsub(fs.readFile("src/shared/Raid.luau"), "require%(script%.Parent:WaitForChild%(\"Stage\"%)%)", '{ ids = { "yakusoku", "iginashi" } }')
	local R = luau.load(luau.compile(src), { debugName = "Raid", environment = env, injectGlobals = true })() :: any
	ok(not R.may(nil) and not R.may("") and not R.may("iginashi") and not R.may("yakusoku_2"), "一章の前は、討伐へ出られない")
	ok(R.may("yakusoku") and R.may("iginashi,yakusoku"), "一章を終えたら、出られる")
	local all = R.check({ yakusoku = 5, hyoka = 4 })
	ok(not all and R.check({ yakusoku = 5, hyoka = 5 }) and not R.check(nil), "替える条件は、二本とも＋5")
end

do -- 地図：升目の大きさ、部屋ごとの晴れ方、記録の足し合わせ
	local D = load("src/shared/ChartData.luau")
	local A = luau.load(luau.compile((string.gsub(fs.readFile("src/shared/Chart.luau"), "require%(script%.Parent:WaitForChild%(\"ChartData\"%)%)", "DATA"))), { debugName = "Chart", environment = { DATA = D }, injectGlobals = true })()
	for i, c in D.list do
		ok(#c.mask == c.rows and #c.mask[1] == c.cols and c.rows * D.cell >= c.high, "升目の数 " .. i)
		for _, q in c.pins do ok(q[1] > 0 and q[1] < D.wide and q[2] > 0 and q[2] < c.high and string.sub(c.mask[q[2] // D.cell + 1], q[1] // D.cell + 1, q[1] // D.cell + 1) ~= "0", "印は、モヤのある所に " .. i .. q[3]) end
		local gx, gy = c.start[1] + c.x0 - c.sect[#c.sect][5], c.y1 - c.start[2] - c.sect[#c.sect][6]
		local u, v, k = A.lay(i, gx, gy)
		ok(math.abs(u - c.start[1]) < 0.2 and math.abs(v - c.start[2]) < 0.2 and k == #c.sect, "入口の場所 " .. i)
		local s = A.mark(i, "", gx, gy)
		ok(#s == math.ceil(c.rows * c.cols / 4) and A.has(s, (v // D.cell) * c.cols + u // D.cell), "立った所が晴れる " .. i)
		ok(A.mark(i, s, gx, gy) == s and A.join(s, s) == s and A.join("", s) == s and A.join(s, "") == s, "同じ所では変わらない " .. i)
		local far = false
		for j = 0, c.rows * c.cols - 1 do if A.has(s, j) and math.sqrt(((j % c.cols + 0.5) * D.cell - u) ^ 2 + ((j // c.cols + 0.5) * D.cell - v) ^ 2) > A.see + 0.01 then far = true end end
		ok(not far, "遠くは晴れない " .. i)
	end
	for i, c in D.list do -- 大物の居る所に立てば、その印の所が晴れる
		local b = c.boss; local gx, gy; for _, q in c.sect do local x, y = b[1] + c.x0 - q[5], c.y1 - b[2] - q[6]; if not gx and x >= q[1] and x <= q[2] and y >= q[3] and y <= q[4] then gx, gy = x, y end end
		ok(gx and A.has(A.mark(i, "", gx, gy), (b[2] // D.cell) * c.cols + b[1] // D.cell), "大物の所 " .. i)
	end
	ok(A.join("10f", "2") == "30f" and A.join("8", "7") == "f", "足し合わせ")
	local s = A.mark(5, "", 0, 28); local c = D.list[5]; local other = false -- 鏡の間に立っても、隣の部屋は晴れない
	for j = 0, c.rows * c.cols - 1 do if A.has(s, j) and string.sub(c.mask[j // c.cols + 1], j % c.cols + 1, j % c.cols + 1) ~= "3" then other = true end end
	ok(s ~= "" and not other, "隣の部屋は晴れない")
end
do -- 依頼板：毎日三枚。遊べる章の物だけ・続けて同じ物が来ない・一度の狩りで足りる
	local function mod(p: string, ps: { [string]: any }) local src = string.gsub(fs.readFile(p), "require%(script%.Parent%.(%w+)%)", "%1"); ps.string, ps.table, ps.math, ps.pairs, ps.tonumber, ps.tostring, ps.typeof = string, table, math, pairs, tonumber, tostring, typeof; return luau.load(luau.compile(src), { debugName = p, environment = ps })() end
	local Fo = mod("src/shared/Forge.luau", { Buff = load("src/shared/Buff.luau"), Config = {}, Tou = { on = false } })
	local Id = { day = function(now) return (now + 9 * 3600) // 86400 end }
	local L = mod("src/shared/Irai.luau", { Forge = Fo, Ido = Id, Config = C })
	for ch = 0, 6 do
		local last, met = nil :: any, {}
		for day = 20000, 20120 do
			local l = L.list(day, ch)
			ok(#l == 3 and L.list(day, ch)[2] == l[2], "三枚")
			for _, q in l do ok(q.ch <= math.max(1, ch), "まだ行けない章の頼み"); met[q.k] = true end
			ok(ch < 2 or l[1].ch ~= l[2].ch, "二枚が、別の章")
			if last then ok(last[1] ~= l[1] and last[2] ~= l[2] and last[3] ~= l[3], "昨日と違う " .. ch .. " " .. day) end
			last = l
		end
		if ch == 6 then for _, p in { L.small, L.big, L.skill } do for _, q in p do ok(met[q.k], "一度も出ない " .. q.k) end end end
	end
	for _, p in { L.small, L.big, L.skill } do for _, q in p do
		local g = L.gift(q); ok(g.tama ~= nil, "礼"); for k in g do ok(k == "zeni" or Fo.items[k] ~= nil, "礼の品 " .. k) end
		for _, r in string.split(q.text, "\n") do ok(utf8.len(r) :: number <= 17, "行が長い " .. r) end
	end end
	local at = 20000 * 86400
	ok(L.read("19999|1|0,0,0|", at) == nil and L.read("", at) == nil and L.read(nil, at) == nil and L.read("x", at) == nil, "昨日の分・空")
	ok(L.read("20000|1|99,0,0|1", at).list[1].got and not L.due("20000|1|99,0,0|1", at) and L.due("20000|1|99,0,0|", at) and L.due("20000|1|99,99,99|123", at) and not L.due("20000|1|99,99,99|1234", at), "受け取れる礼")
end
do -- 章の段ごとに、戻る場所がある（無いと、途中から入った人が章の入口に出て、閉じた道の向こうで詰まる）
	local St, q = fs.readFile("src/shared/Stage.luau"), fs.readFile("src/server/Quest.luau")
	local at, rows = { [4] = "momen = {", [5] = "shami = {", [6] = "zenOut = {", [7] = "watari = {", [8] = "yudono = {", [21] = "shashin = {", [23] = "tobi = {", [24] = "oomushi = {" }, {}
	for l in string.gmatch(St, "[^\n]+") do for c, k in at do if string.find(l, k, 1, true) and string.find(l, "start = {", 1, true) then rows[c] = l end end end
	for _, c in { 4, 5, 6, 7, 8, 21, 23, 24 } do
		local a_ = string.find(q, "\n\tif n == " .. (c == 21 and "Stage.yo1" or c == 23 and "Stage.yo2" or c == 24 and "Stage.yo3" or c) .. " then") :: number; local b = string.find(q, "\n\t%-%-%-%-%-", a_ + 5) or #q; local part, seen = string.sub(q, a_, b), 0
		for _, f in { 'set%("(%w+)"%)', 'done%("(%w+)"' } do for k in string.gmatch(part, "[^%w]" .. f) do seen += 1; ok(string.find(rows[c], "[ {]" .. k .. " = {") ~= nil, c .. "章の段に、戻る場所が無い " .. k) end end
		ok(seen > 8, c .. "章の段を読めていない")
	end
end
do -- つながりの図：人がそろう・線の両端がいる・丸が重ならない・字が全部、焼いてある
	local Kz, Gl, talk = load("src/shared/Kizuna.luau"), load("src/shared/Glyph.luau"), fs.readFile("src/shared/Tale.luau")
	local at: { any }, known: { [string]: boolean } = {}, {}
	local out8 = string.find(fs.readFile("src/shared/Config.luau"), "\nC.ch8 = false", 1, true) == nil -- 八章を出すまでは、八章だけの字は焼いていなくてよい
	local function word_(s: string) for _, c in utf8.codes(s) do ok(Gl.m.map[utf8.char(c)] ~= nil or not out8 and string.find("澪梅", utf8.char(c), 1, true) ~= nil, "つながりの図の、焼いていない字 " .. s) end end
	for name, q in Kz.node do ok(string.find(talk, 'name = "' .. name .. '"', 1, true) ~= nil, "人物の頁にいない " .. name); known[name] = true; word_(name); table.insert(at, { name, q.x, q.y, q.d or 54 }) end
	for name in string.gmatch(talk, '{ name = "([^"]+)", img') do ok(known[name] == true, "つながりの図にいない " .. name) end
	for _, q in Kz.kin do ok(known[q.of] == true, "縁者の元 " .. q.name); word_(q.name); table.insert(at, { q.name, q.x, q.y, 40 }) end
	for _, q in Kz.kin do known[q.name] = true end
	for i, a in at do for j = i + 1, #at do local b = at[j]; ok(math.abs(a[2] - b[2]) > (a[4] + b[4]) / 2 + 6 or math.abs(a[3] - b[3]) > (a[4] + b[4]) / 2 + 24, "丸が重なる " .. a[1] .. " " .. b[1]) end end
	for _, t in Kz.tie do ok(known[t[1]] and known[t[2]], "線の先がいない " .. t[1] .. " " .. t[2]); word_(t[3]) end
end
do -- 人の持ち味：速さと重さを掛けて、どちらもほぼ同じ。名無しは今までと変わらない
	local src = fs.readFile("src/shared/Config.luau"); local q: any = {}
	for who, sp, hd in string.gmatch(src, "\t(%w+) = { speed = ([%d%.]+), hand = ([%d%.]+), line") do q[who] = { tonumber(sp), tonumber(hd) } end
	ok(q.nanashi and q.nanashi[1] == 1 and q.nanashi[2] == 1, "名無しの持ち味は、1のまま")
	ok(q.yoko and q.yoko[1] == 1.12 and q.yoko[2] == 0.9 and math.abs(q.yoko[1] * q.yoko[2] - 1) < 0.02, "陽子の持ち味")
end

do -- どの章も、終わりに「つづく」の行き先がある。人は、来る人の方を向く（前は -z）
	local st = fs.readFile("src/shared/Stage.luau")
	for i = 1, 8 do ok(string.find(st, "Stage.next[" .. i .. "] = ", 1, true) ~= nil or (string.match(st, "Stage%.next = (%b{})") or "") ~= "" and i <= 6, "つづくの行き先が無い章 " .. i) end
	ok(not string.find(fs.readFile("src/client/Quest8.luau"), "atan2(v.X, v.Z)", 1, true), "人の向きが、前後逆")
end
do -- 鞘に納めた時、鍔と鞘の口の間が空かない（どの刀も、鍔は骨の 6.6cm 先に置く）
	local pu, k = fs.readFile("src/client/Puppet.luau"), 0
	ok(string.find(pu, "local GRIP = 0.066", 1, true) ~= nil and string.find(pu, 'b[3] + (bone == "Weapon" and id ~= "pc" and GRIP or 0)', 1, true) ~= nil, "刀を鍔の所へ置いていない")
	local LIM = { kumoi = 0.06 } -- 雲居は、鍔と鰐口が 5cm の厚み
	for id, row in string.gmatch(fs.readFile("src/shared/Swords.luau"), "\n\t(%w+) = ({[^\n]*)") do
		local function ends(name: string): (number?, number?)
			local z, h = string.match(row, name .. " = { [%-%d%.]+, [%-%d%.]+, ([%-%d%.]+), [%d%.]+, [%d%.]+, ([%d%.]+) }")
			if z then return tonumber(z) :: number - tonumber(h) :: number / 2, tonumber(z) :: number + tonumber(h) :: number / 2 end
			return nil, nil
		end
		local mouth = ends("Sheath"); local _, low = ends("Hilt")
		if id == "pc" or not mouth then continue end
		k += 1
		ok((mouth :: number) < (LIM[id] or math.max(0.013, (low or 0) + 0.004)), `{id} の鍔と鞘の間が空いている {mouth}`)
	end
	ok(k >= 23, "測った刀の数 " .. k)
end
do -- 効く刀・馴染みと宿す・今日の刀
	local env = { math = math, string = string, table = table, typeof = typeof, tonumber = tonumber }
	local N = require("@lune/luau").load(fs.readFile("src/shared/Najimi.luau"), { debugName = "Najimi", environment = env })()
	local fo, cf = fs.readFile("src/shared/Forge.luau"), fs.readFile("src/shared/Config.luau")
	local ids, bosses, used = {}, 0, {}
	for id, r in string.gmatch(fo, "\n\t(%w+) = {( name = [^\n]*trait = [^\n]*)") do if string.find(r, " len = ", 1, true) then ids[id] = r end end
	for k, l in N.works do
		bosses += 1
		ok(string.find(cf, "\t" .. k .. " = { name", 1, true) or k == "oni" or k == "shishi" or k == "yopiano", "知らない主 " .. k)
		local free = 0
		for _, id in l do ok(ids[id] and N.soul[id], `{k} の効く刀 {id}`); used[id] = true; if ids[id] and not string.find(ids[id], "outfit", 1, true) then free += 1 end end
		ok(#l <= 4 and free >= 2, k .. " は、買う刀だけになっている")
	end
	ok(bosses == 12, "主の数 " .. bosses)
	for id in ids do ok(id == "pc" or N.soul[id], id .. " に、宿す力が無い"); ok(id == "pc" or id == "mumei" or used[id] or ({ kaminari = 1, naraku = 1, namidaame = 1, ieji = 1 })[id] or id == "jusanya" or id == "meigen",  -- 二章を開けた時に足す（Najimi の頭。ここでは script が無いので足されない。YO2 の里の検査で見る）
		 id .. " の効く相手がいない") end
	local base = {}
	for k in string.gmatch(string.match(fo, "export type Stats = (%b{})") :: string, "(%w+): number") do base[k] = 1 end
	for id, q in N.soul do for _, m in { q.mul or {}, q.add or {} } do for k in m do ok(base[k], `{id} の力 {k} は、刀の力に無い`) end end end
	local s = N.apply(table.clone(base), "mumei,mumei,yatsuka,muen")
	ok(math.abs(s.atk - 1.03) < 1e-6 and math.abs(s.guard - 0.95) < 1e-6 and s.hp == 1, "宿せるのは二つまで、同じ刀は一度")
	local all = {}; for id in N.soul do table.insert(all, id) end; table.sort(all)
	local a, b, seen_, kinds = N.pick(100, 5, all), N.pick(100, 5, all), {}, 0
	ok(#a == 3 and table.concat(a) == table.concat(b) and a[1] ~= a[2] and a[2] ~= a[3], "今日の刀")
	for d = 1, 60 do for _, k in N.pick(20000 + d, 77, all) do if not seen_[k] then seen_[k] = true; kinds += 1 end end end
	ok(kinds >= 22, "今日の刀が偏っている " .. kinds)
	ok(#N.pick(1, 1, { "mumei" }) == 1, "無銘だけの人")
end
print("検査", n, "不合格", bad)
process.exit(bad > 0 and 1 or 0)
