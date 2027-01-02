-- 刀に力を宿す所を、本物の Save で通す: cd rbx && lune run tests/najimi.luau
local fs, lu, serde, pr = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local bad, n = 0, 0
local function ok(v: any, s: string) n += 1; if not v then bad += 1; print("だめ", s) end end
local cache = {}
local SH: any = setmetatable({ WaitForChild = function(_, k) return "shared/" .. k end }, { __index = function(_, k) return "shared/" .. k end })
local env: any
local function with(k: string): any
	local e = table.clone(env); e.script = { Name = k, Parent = string.match(k, "^server") and setmetatable({}, { __index = function(_, c) return "server/" .. c end }) or SH }
	return e
end
local function req(k: string): any
	if cache[k] == nil then cache[k] = lu.load(fs.readFile("src/" .. k .. ".luau"), { debugName = k, environment = with(k) })() end
	return cache[k]
end
local stored: any = {}
local store = { GetAsync = function(_, k) return stored[k] end, UpdateAsync = function(_, k, f) stored[k] = f(stored[k]) end }
local services: any = { RunService = { IsServer = function() return true end, IsStudio = function() return true end }, HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, v) return serde.decode("json", v) end },
	ReplicatedStorage = { WaitForChild = function(_, c) return c == "Shared" and SH or { GetAttribute = function() return nil end } end, FindFirstChild = function() return nil end, Shared = SH }, MarketplaceService = { UserOwnsGamePassAsync = function() return false end },
	DataStoreService = { GetDataStore = function() return store end }, Players = {} }
env = { require = req, Enum = { CreatorType = { User = 1 } }, typeof = typeof, os = os, task = { spawn = function(f, ...) f(...) end, wait = function() end },
	game = { CreatorType = 2, CreatorId = 0, GetService = function(_, k) return services[k] end } }
for _, k in { "math", "string", "table", "utf8", "tostring", "tonumber", "pairs", "ipairs", "next", "pcall", "error", "assert", "setmetatable", "print", "select", "unpack", "bit32", "buffer" } do if rawget(env, k) == nil then rawset(env, k, ({ math = math, string = string, table = table, utf8 = utf8, tostring = tostring, tonumber = tonumber, pairs = pairs, ipairs = ipairs, next = next, pcall = pcall, error = error, assert = assert, setmetatable = setmetatable, print = print, select = select, bit32 = bit32, buffer = buffer } :: any)[k]) end end
local rb = require("@lune/roblox"); for _, k in { "Vector3", "CFrame", "Color3", "Vector2" } do rawset(env, k, (rb :: any)[k]) end
rawset(env, "Random", { new = function() return { NextNumber = function() return 0.5 end, NextInteger = function(_, a) return a end } end })
rawset(env, "workspace", { GetAttribute = function() return nil end, WaitForChild = function() return nil end, GetServerTimeNow = function() return os.time() end })
req("shared/Config").maga = true
local Save, Forge, Najimi = req("server/Save"), req("shared/Forge"), req("shared/Najimi")
local at: any = {}
local p: any = { UserId = 7, SetAttribute = function(_, k, v) at[k] = v end, GetAttribute = function(_, k) return at[k] end }
local function json(k: string): any return serde.decode("json", at[k]) end
stored.u7 = { gear = { yakusoku = 1, uemura = 0, yatsuka = 0 }, use = { blade = "yakusoku", ["yado_uemura"] = "nanika" }, kills = { gaki = 3 } }
Save.load(p)
ok(at.Blade == "yakusoku" and at.Yado == "", "初めの姿 " .. tostring(at.Blade))
ok(not Save.yado(p, "uemura", "yakusoku"), "なじむ前は、宿せない")
local full; for i = 1, 5 do full = Save.tame(p, true); ok((full ~= nil) == (i == 5), "五度目で満ちる " .. i) end
ok(json("Naji").yakusoku == 50 and Save.tame(p, true) == nil, "満ちたら増えない")
ok(json("Kills")["@yakusoku"] == nil and json("Kills").gaki == 3, "祓った数に混ざらない")
ok(Save.yado(p, "uemura", "yakusoku") and json("Yados").uemura == "yakusoku", "宿す")
ok(not Save.yado(p, "yakusoku", "yakusoku") and not Save.yado(p, "uemura", "yatsuka") and not Save.yado(p, "kumoi", "yakusoku") and not Save.yado(p, "uemura", "nanika"), "自分・なじんでいない刀・持っていない刀・知らない名は、だめ")
Save.equip(p, "blade", "uemura"); for _ = 1, 5 do Save.tame(p, true) end
ok(at.Yado == "yakusoku" and math.abs(Forge.stats("uemura", 0, "").deep - 1) < 1e-6, "差すと、力が付く")
Save.equip(p, "blade", "yatsuka"); for _ = 1, 50 do Save.tame(p, false) end
ok(json("Naji").yatsuka == 50, "小さい妖怪なら、五十")
ok(Save.yado(p, "uemura", "yatsuka") and not Save.yado(p, "uemura", "mumei"), "二つまで")
ok(Save.yado(p, "uemura", "yakusoku") and json("Yados").uemura == "yatsuka", "外す")
Save.flush(p); ok(stored.u7.use.yado_uemura == "yatsuka" and stored.u7.kills["@yakusoku"] == 50 and stored.u7.gear.yakusoku == 1, "書き残る")
ok(#string.split(at.Kyo, ",") == 3 and Save.lucky(p) == (table.find(string.split(at.Kyo, ","), at.Blade) ~= nil), "今日の刀 " .. at.Kyo)
-- 銭
local Zeni, Ban = req("shared/Zeni"), req("shared/Ban")
for id in Forge.items do
	local b, v = Zeni.buy(id), Zeni.sell(id)
	ok((v == nil) == (b == nil) and (b == nil or b >= v * 4), "売り値と買い値 " .. id)
end
ok(Zeni.buy("tsuno") == nil and Zeni.buy("kinba") == nil and Zeni.buy("hatsuhi") == nil, "主と催しの素材は、店に無い"); ok(Zeni.sell("tsuno") == nil and Zeni.sell("byo") == nil, "主の素材は、売れない")
for done = 0, 8 do for d = 1, 40 do
	local l, seen = Zeni.shelf(d, done), {}
	ok(#l >= 2 and #l <= 6 and l[1] == "tama", "棚の数")
	for _, id in l do ok(not seen[id] and Zeni.buy(id) ~= nil and (id == "tama" or Zeni.home[id] <= math.max(1, done)), "棚の品 " .. id); seen[id] = true end
end end
for _, id in Forge.itemOrder do if Zeni.buy(id) and id ~= "tama" then local hit = false; for d = 1, 120 do hit = hit or table.find(Zeni.shelf(d, 8), id) ~= nil end; ok(hit, "いつかは並ぶ " .. id) end end
Save.leave(p); p.UserId = 8; stored.u8 = { mat = { kami = 5, zeni = 100 } }; at = {}; Save.load(p)
local function mat(k: string): number return json("Mat")[k] or 0 end
ok(Save.shop(p, "sell", "kami", 2) and mat("kami") == 3 and mat("zeni") == 100 + 2 * Zeni.sell("kami"), "売る")
ok(not Save.shop(p, "sell", "kami", 4) and not Save.shop(p, "sell", "zeni", 1) and not Save.shop(p, "sell", "mumei", 1), "無い物・銭・刀は、売れない")
for _, v in { 0, -1, 0.5, 0 / 0, 1e9, math.huge } do ok(not Save.shop(p, "sell", "kami", v) and not Save.shop(p, "buy", "tama", v), "おかしな数") end
Save.give(p, { zeni = 20000 })
local z = mat("zeni"); ok(Save.shop(p, "buy", "tama", 1) and mat("tama") == 1 and mat("zeni") == z - Zeni.buy("tama"), "買う")
ok(not Save.shop(p, "buy", "tama", 5) and Save.shop(p, "buy", "tama", 4) and not Save.shop(p, "buy", "tama", 1), "一日に五つまで")
ok(at.Shop == "tama=5", "買った数 " .. tostring(at.Shop))
ok(not Save.shop(p, "buy", "tsuno", 1), "棚に無い物は、買えない")
z = mat("zeni"); ok(Save.shop(p, "suji", "yuki", 1) and at.Suji == "yuki" and at.Sujis == "yuki" and mat("zeni") == z - 300, "色を買う")
ok(Save.shop(p, "suji", "moto", 1) and at.Suji == "" and Save.shop(p, "suji", "yuki", 1) and at.Suji == "yuki" and mat("zeni") == z - 300, "色を替える")
ok(not Save.shop(p, "suji", "nanika", 1), "無い色")
Save.flush(p); ok(stored.u8.mat.zeni == z - 300 and stored.u8.use.suji == "yuki", "銭が書き残る")
Save.give(p, { zeni = -(mat("zeni")) }); ok(not Save.shop(p, "suji", "kin", 1) and mat("zeni") == 0, "足りなければ、買えない")
-- 番付
ok(Save.best(p, "t_1_1", 6234) and not Save.best(p, "t_1_1", 7000) and Save.best(p, "t_1_1", 5999) and Save.mine(p, "t_1_1") == 5999, "速い記録だけ残る")
ok(Ban.read("t_1_3") == "t" and Ban.read("kills") == "kills" and not Ban.read("t_1_4") and not Ban.read("t_99_1") and not Ban.read("x") and not Ban.read(3), "番付の名")
ok(Ban.time(6234) == "1分02秒34" and Ban.time(959) == "9秒59", "時間の書き方 " .. Ban.time(6234))
local day_ = req("shared/Ido").day(os.time())
Save.kurai(p, "kills", 11); ok(at.Kurai == "", "十一位には付かない")
Save.kurai(p, "t_1_2", 3); ok(at.Kurai == "赤鬼祓い・鬼　三位", "称号 " .. tostring(at.Kurai))
Save.kurai(p, "kills", 5); ok(string.find(at.Kurai, "三位") ~= nil, "上の位を残す")
Save.kurai(p, "kills", 1); ok(at.Kurai == "祓った数　一位", "一位に替わる")
Save.kurai(p, "kills", nil); ok(at.Kurai == "", "外れたら消える")
ok(Ban.word((day_ - 7) .. ":1:kills", day_, req("shared/Yokai").list) == "" and Ban.word("x", day_, {}) == "", "古い称号は消える")
local od: any = {}
services.DataStoreService.GetOrderedDataStore = function(_, k) od[k] = od[k] or {}; local t = od[k]; return { UpdateAsync = function(_, u, f) t[u] = f(t[u]) end,
	GetSortedAsync = function(_, asc, c) local l = {}; for u, v in t do table.insert(l, { key = u, value = v }) end; table.sort(l, function(a, b) if asc then return a.value < b.value end return a.value > b.value end); return { GetCurrentPage = function() return l end } end } end
services.Players.GetPlayers = function() return {} end; services.Players.GetNameFromUserIdAsync = function(_, u) return "n" .. u end
local Bz = req("server/Banzuke")
for i, v in { 500, 300, 900 } do p.UserId = i; Bz.post(p, "t_2_1", v); Bz.post(p, "t_2_1", v + 50); Bz.post(p, "kills", v); Bz.post(p, "kills", v - 50) end
local l = Bz.list("t_2_1"); ok(#l == 3 and l[1][1] == 2 and l[1][3] == 300 and l[3][3] == 900 and l[1][2] == "n2", "速い順")
l = Bz.list("kills"); ok(l[1][3] == 900 and l[3][3] == 300, "多い順")
ok(Bz.list("nanika") == nil, "無い番付")
-- 勾玉
do
	local Maga, Stage, Outfit = req("shared/Maga"), req("shared/Stage"), req("shared/Outfit")
	local all: any = {}; for i = 1, 8 do for lv = 1, 3 do all[Stage.ids[i] .. (lv > 1 and "_" .. lv or "")] = true end end
	ok(Maga.earned(all) == 80 and Maga.earned({}) == 0 and Maga.earned({ koto1 = true, raid_shishi = true, yo1 = true }) == 0, "章の分は、合わせて80")
	Save.leave(p); p.UserId = 9; stored.u9 = { won = { [Stage.ids[1]] = true } }; at = {}; Save.load(p)
	ok(Save.maga(p) == 2 and json("Mat").maga == 2, "前に終えた人にも付く")
	Save.win(p, Stage.ids[1]); ok(Save.maga(p) == 2, "二度目は付かない")
	Save.win(p, Stage.ids[1] .. "_2"); Save.win(p, Stage.ids[1] .. "_3"); ok(Save.maga(p) == 10, "鬼と地獄")
	Save.give(p, { maga = 139 }); Save.equip(p, "maga", "guren"); ok(not Save.own(p, "guren") and Save.maga(p) == 149, "149では替えられない")
	Save.give(p, { maga = 1 })
	for _, id in { "uragoromo", "shogatsu", "kaihatsu", "yoko", "nashi" } do Save.equip(p, "maga", id); ok(Save.maga(p) == 150, "課金の装いの他は、替えられない " .. id) end
	Save.equip(p, "maga", "guren"); ok(Save.own(p, "guren") and Save.maga(p) == 0 and at.Skin == "guren", "150で紅蓮と替わり、すぐ着る")
	Save.give(p, { maga = 150 }); Save.equip(p, "maga", "guren"); ok(Save.maga(p) == 150, "持っている物には、使わない")
	Save.flush(p); Save.leave(p); at = {}; Save.load(p); ok(Save.own(p, "guren") and Save.maga(p) == 150 and stored.u9.mat.maga == 140, "入り直しても同じ")
	if Outfit.of.kitsunebi then -- およう本人がまだの人は、狐火を求められず、買っていても着られない
		local M = services.MarketplaceService; local asked = 0; local old, oldp = M.UserOwnsGamePassAsync, M.PromptGamePassPurchase
		M.PromptGamePassPurchase = function() asked += 1 end
		Save.equip(p, "maga", "kitsunebi"); Save.equip(p, "buy", "kitsunebi"); ok(Save.maga(p) == 150 and asked == 0 and not Save.own(p, "kitsunebi"), "八章の前は、狐火を求められない")
		M.UserOwnsGamePassAsync = function(_, _, id) return id == Outfit.of.kitsunebi.pass end
		Save.leave(p); at = {}; Save.load(p); Save.equip(p, "skin", "kitsunebi"); ok(not Save.own(p, "kitsunebi") and at.Skin ~= "kitsunebi", "買っていても、八章の前は着られない")
		local n = Save.maga(p); Save.win(p, Stage.ids[8]); local n2 = Save.maga(p); ok(Save.own(p, "kitsunebi") and string.find(at.Skins, "kitsunebi") ~= nil and n2 > n, "八章を終えると、着られる")
		Save.equip(p, "skin", "kitsunebi"); ok(at.Skin == "kitsunebi", "着られた"); Save.equip(p, "maga", "kitsunebi"); ok(Save.maga(p) == n2, "買った人から、まが玉は取らない")
		M.UserOwnsGamePassAsync = old; Save.leave(p); at = {}; Save.load(p); ok(not Save.own(p, "kitsunebi"), "買っていない人")
		Save.equip(p, "buy", "kitsunebi"); ok(asked == 1, "八章の後は、求められる"); Save.equip(p, "maga", "kitsunebi"); ok(Save.own(p, "kitsunebi") and Save.maga(p) == n2 - 150 and at.Skin == "kitsunebi", "まが玉150と替わる")
		M.PromptGamePassPurchase = oldp
	end
	for id, o in Outfit.of do ok(Maga.can(id) == (o.pass > 0 and not o.dev), "替えられる装い " .. id) end
	ok(Save.shop(p, "sell", "maga", 1) == nil or not Save.shop(p, "sell", "maga", 1), "銭丸には売れない")
end
do -- 段位
	local Dan, Z, C = req("shared/Dan"), req("shared/Zeni"), req("shared/Config")
	C.dan = true
	ok(Dan.of(9) == 0 and Dan.of(10) == 1 and Dan.of(59) == 2 and Dan.of(550) == 10 and Dan.next(550) == nil and Dan.next(12) == 18 and Dan.name(0) == "無段", "段の境")
	ok(Dan.after(0, 0, true) == 10 and Dan.after(12, 0, false) == 10 and Dan.after(5, 0, false) == 1 and Dan.after(0, 0, false) == 0, "上がり下がり。段は下がらない")
	ok(Dan.after(10, 360, true) == 30 and Dan.after(360, 10, true) == 364, "上の人から取るほど、多く上がる")
	local t0 = 1798729200 -- 2027-01-01 00:00 日本
	ok(Dan.month(t0 - 1) == "202612" and Dan.month(t0) == "202701" and Dan.read("202612:88", t0 - 1) == 88 and Dan.read("202612:88", t0) == 0 and Dan.read("x", t0) == 0, "月が替わると、始めから " .. Dan.month(t0))
	Save.leave(p); p.UserId = 12; stored.u12 = {}; at = {}; Save.load(p)
	ok(at.Dan == 0 and Save.shop(p, "suji", "tsuki", 1) == nil, "段の色は、買えない")
	local v, up, coin = Save.rise(p, 0, 0, true); ok(v == 10 and up == 1 and coin == 20 and at.Dan == 10 and json("Mat").zeni == 20, "初段で20文")
	v, up, coin = Save.rise(p, 10, 0, false); ok(v == 10 and up == 0 and coin == 0, "取られても、段は残る")
	v, up, coin = Save.rise(p, 50, 100, true); ok(v == 64 and up == 3 and coin == 60 and Save.shop(p, "suji", "tsuki", 1) ~= nil and at.Suji == "tsuki", "三段で、月の色 " .. v .. " " .. up)
	ok(Save.shop(p, "suji", "yoru", 1) == nil, "夜の色は、まだ")
	Save.flush(p); Save.leave(p); at = {}; Save.load(p); ok(at.Dan == 64 and at.Suji == "tsuki" and Save.mine(p, "dan") == 64, "入り直しても残る")
	Save.kurai(p, "dan", 2); ok(at.Kurai == "手合わせ　二位", "称号 " .. tostring(at.Kurai))
	Bz.post(p, "dan", 64); Bz.post(p, "dan", 60); local r = Bz.list("dan"); ok(#r == 1 and r[1][3] == 60 and od["Ban1_dan_" .. Dan.month(os.time())] ~= nil, "段位の番付は、いまの点")
	for _, q in Z.color do ok((q.dan ~= nil) == (q.cost == 0), "値 " .. q.id) end
end
do -- 手合わせ：どの刀・どちらの人でも、振り続けた時の強さがそろう
	local Sh, C, O = req("shared/Shiai"), req("shared/Config"), req("shared/Outfit")
	local lo, hi, l = 1e9, 0, {}
	for id in Forge.swords do
		local n = C.first[id]
		ok(n ~= nil and C.slash[n] ~= nil, "型がある " .. id)
		if not n or not C.slash[n] then continue end
		for _, skin in { "", "yoko" } do
			local h, q = O.hito(skin), Forge.stats(id, 0, "").speed
			local x, d, t = n, 0, 0
			repeat local s = C.slash[x]; local v = Sh.dmg(id, x, 0, h.hand, q); ok(v >= 3 and v <= 30, "一太刀の重さ " .. x .. " " .. v); d += v; t += s.cancel / (s.speed * q * h.speed); x = s.next until x == n or not x
			local r = d / t; lo, hi = math.min(lo, r), math.max(hi, r); table.insert(l, string.format("%s%s %.1f", id, skin == "" and "" or "+", r))
			ok(Sh.may(id, n) and not Sh.may(id, id == "mumei" and "uemura_1" or "slash1"), "差している刀の型だけ " .. id)
		end
	end
	print("手合わせの強さ（一秒あたり）", string.format("%.1f〜%.1f", lo, hi)); ok(hi / lo < 1.12, "刀の差は一割ほど " .. table.concat(l, " "))
end
print("検査", n, "不合格", bad); pr.exit(bad > 0 and 1 or 0)
