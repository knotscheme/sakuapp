-- 百灯の塔の決まりの検査: cd rbx && lune run tests/tou.luau
local fs, lu = require("@lune/fs"), require("@lune/luau")
local C = { tou = true, M = 3.2, mobs = { kamaitachi = {}, tengu = {} } }
local T = lu.load(fs.readFile("src/shared/Tou.luau"), { environment = setmetatable({ script = { Parent = { WaitForChild = function(_, k) return k end } }, require = function() return C end }, { __index = getfenv() }) })()
local bad, n = 0, 0
local function ok(v: any, s: string) n += 1; if not v then bad += 1; print("✗", s) end end
local src = fs.readFile("src/shared/Config.luau")
for f = 1, T.top do
	local w = T.waves(f)
	ok(#w >= 1, "群れ " .. f)
	for _, l in w do ok(#l <= 4, "多すぎ " .. f); for _, k in l do ok(string.find(src, "\n%s*" .. k .. " = {"), "居ない妖怪 " .. k) end end
	ok(T.big(f) == (#w == 1), "主の階は一組 " .. f)
	local g, h = T.prize(f, { [w[#w][1]] = { aa = 1, tama = 2 } }), T.prize(math.max(1, f - 1), {})
	ok(g.aa and g.zeni > 0 and (g.maga or 0) == (f % 10 == 0 and 3 or 0), "褒美 " .. f); ok(g.tama >= h.tama, "玉鋼が減る")
	local a, b = T.level(f), T.level(f + 1); ok(b.hp > a.hp and b.dmg > a.dmg and b.pace <= a.pace, "強さ")
	ok(T.fit(f, T.start(f)) == T.start(f) , "灯の階 " .. f)
end
ok(T.fit(9, 11) == 1 and T.fit(10, 11) == 11 and T.fit(50, 51) == 41 and T.fit(33, 0 / 0) == 1 and T.fit(5, "x") == 1, "選べる階")
ok(T.write(T.read("1,2,3,1,0,0,31")) == "1,2,3,1,0,0,31", "設定の往復"); ok(T.write(T.read("9,9,x,-1,2,,0.5")) == T.write(T.std), "おかしな設定")
local s = T.read(nil); ok(T.next(s, 4, true) == 5 and T.next(s, 4, false) == 4 and T.next(s, 50, true) == 0, "ふつう")
s.boss = 1; ok(T.next(s, 9, true) == 0 and T.next(s, 8, true) == 9, "主の前"); s.won = 2; ok(T.next(s, 9, true) == 9, "くり返す"); s.won = 3; ok(T.next(s, 2, true) == 0, "止まる")
s.lost = 2; ok(T.next(s, 17, false) == 11, "灯の階から"); s.lost = 3; ok(T.next(s, 17, false) == 1, "一階から"); s.lost = 4; ok(T.next(s, 17, false) == -1, "里へ")
ok(T.score(12, 30) > T.score(12, 31) and T.score(13, 900) > T.score(12, 1), "番付の並び"); local f, t = T.unscore(T.score(12, 34.5)); ok(f == 12 and math.abs(t - 34.5) < 0.01, "番付の読み")
local v, z = T.daily("", 7, 20); ok(v == 20 and z == "7:20", "銭"); v, z = T.daily("7:590", 7, 20); ok(v == 10 and z == "7:600", "銭の上限"); v = T.daily("7:600", 7, 20); ok(v == 0, "銭切れ"); v = T.daily("6:600", 7, 20); ok(v == 20, "日替わり")
local function dr(...) local o, m = T.drop(...); return o, m end
local o, m = dr(10, false, 0, 0, 9, true); ok(next(o) == nil and m == nil, "自動では、刀の素材は出ない")
o, m = dr(10, true, 0.1, 1, 0, false); ok(o.kusuritsubo == 1 and m == 0, "当たり"); o, m = dr(10, true, 0.9, 1, 2, true); ok(not o.kusuritsubo and m == 3, "外れを数える")
o, m = dr(10, true, 0.9, 1, 5, false); ok(o.kusuritsubo == 1 and m == 0, "五回外れたら、次は必ず")
o, m = dr(50, true, 0.9, 1, 0, true); ok(o.hidane == 1, "火種：初めては必ず"); o, m = dr(50, true, 0.9, 1, 9, false); ok(not o.hidane and m == 10, "火種：外れ"); o, m = dr(50, true, 0.9, 1, 10, false); ok(o.hidane == 1, "火種：十回の次")
o, m = dr(21, false, 1, 0, 0, false); ok(o.hyakutou == 1 and m == nil, "芯は自動でも"); ok(next((dr(20, false, 1, 0, 0, false))) == nil, "芯は21階から")
local mat = { kusuritsubo = 3, hyakutou = 30, hidane = 1, tama = 60, zeni = 3000 }
local g = { tsujikaze = 5, hataori = 5, kumoi = 5 }
ok(T.lack("kaminari", g, mat) == nil, "打てる"); ok(T.lack("naraku", g, mat) == "sword", "刀が足りない"); g.kumoi = 4; ok(T.lack("kaminari", g, mat) == "lv", "鍛え足りない"); g.kumoi = 5
mat.kusuritsubo = 2; ok(T.lack("kaminari", g, mat) == "mat", "素材が足りない"); g.kaminari = 0; ok(T.lack("kaminari", g, mat) == "none", "もう持っている")
local used = {}; for _, id in T.shinOrder do ok(#T.shin[id].from == 3, "三本 " .. id); for _, k in T.shin[id].from do ok(not used[k] and string.find(fs.readFile("src/shared/Forge.luau"), "\n%s*" .. k .. " = { name"), "元の刀 " .. k); used[k] = true end end
ok(#T.shinOrder == 4 and #T.itemOrder == 6, "伝説の刀は四本")
print("調べた", n, "だめ", bad); if bad > 0 then require("@lune/process").exit(1) end
