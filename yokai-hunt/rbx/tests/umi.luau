-- 七章の潮と灯台の光を、時計を進めて確かめる: cd rbx && lune run tests/umi.luau
local fs, lu, pr = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local bad, n = 0, 0
local function ok(v: any, s: string) n += 1; if not v then bad += 1; print("だめ", s) end end
local T = 1000
local function run(path: string, env: any): any return lu.load(fs.readFile(path), { debugName = path, environment = env })() end
local Umi = run("src/shared/Umi.luau", {})
-- 潮：渡れる時は、必ずフジツボの下が見えている。待つ長さは、ひと巡りの半分ほど
local open, wait, worst = 0, 0, 0
for i = 0, Umi.ROUND * 10 - 1 do
	local t = i / 10
	if Umi.open(t) then open += 1; ok(Umi.level(t) <= Umi.SHELL + 0.07, "潮が高いのに渡れる"); wait = 0 else wait += 0.1; worst = math.max(worst, wait) end
end
print(string.format("潮：渡れる %.1f 秒 / %d 秒　待つのは長くて %.1f 秒", open / 10, Umi.ROUND, worst))
ok(open / 10 > 10 and worst < 22, "潮の待ちが長い")
-- 光：本物の Quest を、作り物の海坊主で動かす
local d = run("src/shared/Stage7.luau", {})
local at, said = {}, {}
local State = { GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end }
local pos = { 0, 47 }
local boss = { o = { SetAttribute = function() end }, plan = { clip = "idle" }, kind = "umibozu" }
local Mobs = { count = 0, where = function() return -pos[1] * 3.2, pos[2] * 3.2, 0, 0 end, spawn = function() return boss end }
local mods = { Config = { M = 3.2, foe = {} }, Stage = { n = 7, path = d, P = { gates = {} }, raid = 20 }, Umi = Umi, Mobs = Mobs, Story = setmetatable({}, { __index = function() return { note = {}, clues = {} } end }) }
local Chapter: any = { run = 1, step = "boss", keys = {}, stop = function() end, resume = function() end, waves = function() end, clue = function() end, quiet = function() return true end }
Chapter.set = function(s) Chapter.step = s end
local env = { require = function(x) return mods[x] end, game = { GetService = function() return { Shared = { Config = "Config", Stage = "Stage", Umi = "Umi", Story = "Story" } } end }, script = { Parent = { Mobs = "Mobs" } }, workspace = { GetServerTimeNow = function() return T end }, task = { delay = function(_, f) f() end, spawn = function(f) f() end, wait = function() end } }
run("src/server/Quest.luau", env)(Chapter, State, function(k) table.insert(said, k) end, function() end)
Chapter.step = "last"; Chapter.tick({ { 0, 30 } }, T) -- 岩へ踏み入る → 現れる
ok(Chapter.boss == boss, "海坊主が現れない")
local function go(sec: number, spots: any, f: (() -> ())?): number
	local lit, k = 0, 0
	for _ = 1, sec * 10 do T += 0.1; if f then f() end; pos[1] = 6 * math.sin(T * 0.3); Chapter.tick(spots, T); k += 1; if boss.lit then lit += 1 end; ok(Mobs.light(boss) == (boss.lit == true), "光と刃がずれる") end
	return lit / k
end
local solo = go(140, { { 0, 40 } })
print(string.format("一人：光が当たっている割合 %.0f%%", solo * 100)); ok(solo > 0.45 and solo < 0.85, "一人の時の光"); ok(at.Keeper == false, "一人なのに担当がいる")
local two = { { 0, 40 }, { d.pt.door[1], d.pt.door[2] } }
local keep = go(40, two, function() Chapter.look("beam:" .. Umi.dir(d.pt.todai, pos[1], pos[2]), d.pt.door[1], d.pt.door[2]) end)
print(string.format("二人：照らし続けた割合 %.0f%%", keep * 100)); ok(keep > 0.95, "担当がいるのに外れる"); ok(at.Keeper == true, "担当になっていない")
go(3, two, function() Chapter.look("beam:-24", d.pt.door[1], d.pt.door[2]) end); ok(not boss.lit, "よそを向いても当たる")
go(3, two, function() Chapter.look("beam:0", 0, 40) end); ok(at.Keeper == false, "遠くから灯りを回せる")
Chapter.look("beam:nan", d.pt.door[1], d.pt.door[2]); Chapter.look("beam:", d.pt.door[1], d.pt.door[2]); go(2, two); ok(at.Beam == at.Beam, "向きが壊れる")
boss.lit = false; boss.plan.clip = "kneel"; ok(Mobs.light(boss), "膝をついた時に斬れない")
print("検査", n, "不合格", bad); if bad > 0 then pr.exit(1) end
