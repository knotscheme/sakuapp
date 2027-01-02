-- 名寄せの二択（shared/Yose）と、助け舟の時計（server/Tasuke）: cd rbx && lune run tests/tasuke.luau
local fs, lu = require("@lune/fs"), require("@lune/luau")
local bad, n = 0, 0
local function ok(v: any, s: string) n += 1; if not v then bad += 1; print("だめ", s) end end
local function run(path: string, env: any): any return lu.load(fs.readFile(path), { debugName = path, environment = env })() end
-------------------------------------------------- 名寄せ
local Y = run("src/shared/Yose.luau", {})
local Room = { clues = {}, note = nil }
local r = fs.readFile("src/shared/Room.luau"); local i = string.find(r, "R.note = {", 1, true) :: number
Room.note = lu.load("return " .. string.match(string.sub(r, i + 9), "^(%b{})"))()
local S = run("src/shared/Story.luau", { script = { Parent = { Room = "Room" } }, require = function() return Room end })
local left, all = 0, 0
for c = 1, 8 do
	local pages = S[c].notes or { S[c] }
	for p, pg in pages do for k, q in pg.note do
		local d = Y.duo(c, p, k)
		local s = c .. "章 " .. p .. " 欄" .. k
		ok(#d == 2 and d[1] ~= d[2], s .. " 二つ、違う候補")
		ok(q.list[d[1]] and q.list[d[2]], s .. " 候補が、ある")
		if S[c].blank then ok(q.ok == 0, s .. " 六章は、答えが無い")
		else ok(d[1] == q.ok or d[2] == q.ok, s .. " 片方が、答え"); all += 1; if d[1] == q.ok then left += 1 end end
	end end
end
ok(left / all > 0.3 and left / all < 0.7, "答えの並びが、片寄っていない " .. left .. "/" .. all)
-------------------------------------------------- 時計
local T = { AT = { 30, 60, 90 } }
local now, place, looked = 0, "a", {}
T.next = function(s) if s == "nazo" then return place and { x = 1, y = 2, what = place } or nil elseif s == "michi" then return { x = 3, y = 4, what = "@aruku" } end return nil end
local K = run("src/server/Tasuke.luau", { game = { GetService = function() return { Shared = {} } end }, require = function() return T end })
local at = { Wave = 0 }
local St = { GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end }
local Ch = { step = "nazo", run = 1, look = function(w, x, y) table.insert(looked, { w, x, y, now }) end, tick = function(l) table.insert(looked, { "tick", l[1][1], l[1][2], now }) end }
local function go(sec, busy) local e = now + sec; while now < e - 1e-6 do now += 0.1; K.tick(Ch, St, function() end, busy == true, { { 0, 0 } }, now, 0.1) end end
go(29); ok(at.Tasuke == 0, "29秒：まだ")
go(2); ok(at.Tasuke == 1, "31秒：光る")
go(30); ok(at.Tasuke == 2, "61秒：考え方")
K.call(St); go(3); ok(#looked == 0, "札の出る前は、頼めない")
go(27); ok(at.Tasuke == 3, "91秒：頼める")
go(60); ok(#looked == 0, "頼まなければ、勝手に進まない")
go(5, true); ok(at.Tasuke == 0 and #looked == 0, "敵が来たら、引っこむ")
go(1); ok(at.Tasuke == 3, "祓い終えたら、続きから")
K.call(St); go(0.3); ok(at.Tasuke == 4 and #looked == 1 and looked[1][1] == "a" and looked[1][2] == 1, "頼んだら、すぐ一手")
place = "b"; go(2); ok(#looked == 2 and looked[2][1] == "b" and looked[2][4] - looked[1][4] > 1.5, "続けて次の手。間を空ける")
place = nil; go(5); ok(at.Tasuke == 0 and #looked == 2, "待つ間は、何もしない")
place = "c"; go(0.2); ok(#looked == 3, "待ったら、また続ける")
Ch.step = "aruku"; go(3); ok(at.Tasuke == 0 and #looked == 3, "段が変わったら、頼みは終わり")
Ch.step, place = "nazo", "a"; go(25); place = "b"; go(10); ok(at.Tasuke == 0, "一つ進んだら、数え直す")
place = "a"; go(21); ok(at.Tasuke == 1, "間違えて戻っても、数え直さない")
Ch.step = "michi"; go(91); K.call(St); go(0.2); ok(looked[#looked][1] == "tick" and looked[#looked][2] == 3, "歩く謎は、正しい出口を通す")
at.Wave = -1; go(5); ok(at.Tasuke == 0, "敵の出る前ぶれの間も、引っこむ")
print(bad == 0 and "合格" or "不合格", n, "だめ", bad)
