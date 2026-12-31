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
print("検査", n, "不合格", bad); pr.exit(bad > 0 and 1 or 0)
