-- 試合場の置き場所を確かめる：道がつながり、当たりにふさがれていないか。並びは /tmp/kakoi.json へ（下見は GLB=village tools/kakoi_look.py）
local fs, net, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/luau")
local V = luau.load(fs.readFile("src/shared/Village.luau"))() :: any
local env = { script = { Parent = { WaitForChild = function() return "c" end } }, require = function() return { M = 3.2, duel = true, first = {}, slash = {} } end }
for _, k in { "math", "string", "table", "ipairs", "pairs" } do env[k] = ({ math = math, string = string, table = table, ipairs = ipairs, pairs = pairs })[k] end
local S = luau.load(fs.readFile("src/shared/Shiai.luau"), { environment = env })() :: any
local own = #V.solid
S.lay(V)
local om = luau.load(fs.readFile("src/shared/Omen.luau"), { environment = setmetatable({ script = { Parent = {} }, require = function() return { omen = true } end }, { __index = setmetatable({ Vector2 = { new = function() end } }, { __index = env }) }) })() :: any
om.lay(V) -- お面屋の屋台も、道をふさがないか見る
local bad = 0
local function ok(n: string, v: boolean) if not v then bad += 1; print("✗", n) end end
local function hit(x: number, y: number, r: number): any
	for i, s in V.solid do
		local a = math.rad(-s[3]); local dx, dy = x - s[1], y - s[2]
		local u, v = dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
		if math.abs(u) < s[4] / 2 + r and math.abs(v) < s[5] / 2 + r then return i end
	end
	return nil
end
for k, c in S.corr do for i = 0, 40 do local u = i / 40; local x, y = c[1] + (c[3] - c[1]) * u, c[2] + (c[4] - c[2]) * u; local h = hit(x, y, 0.4); ok(string.format("道 %d (%.1f, %.1f) を、%s がふさぐ", k, x, y, tostring(h)), h == nil) end end
for a = 0, 350, 10 do for d = 0, S.ring do local x, y = S.at[1] + math.cos(math.rad(a)) * d, S.at[2] + math.sin(math.rad(a)) * d; ok("輪の中に、当たりがある", hit(x, y, 0.4) == nil) end end
-- お面屋の前は、道のまん中から店主のそばまで、体の幅で歩いて行ける。通りも、二人がすれ違える
for i = 0, 20 do local u = i / 20; ok("お面屋の前へ行ける", hit(om.npc[1] * u, om.npc[2] - 1.0, 0.35) == nil) end
for y = 9, 16, 0.25 do ok("通りがふさがらない " .. y, hit(-3.2, y, 0.35) == nil and hit(0, y, 0.6) == nil) end
ok("門の向こうへ出ない", S.at[2] - S.out > V.gate[2] + 5)
print("試合場の置き場所", bad == 0 and "合格" or "不合格 " .. bad)
local parts = { { class = "Part", cf = { 0, -0.56 * 3.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, size = { 700, 3.2, 700 }, color = { 0.27, 0.23, 0.17 } } }
for _, w in S.tawara() do table.insert(parts, { class = "Part", cf = { -w[1] * 3.2, 0.06, w[2] * 3.2, math.cos(math.rad(w[3])), 0, math.sin(math.rad(w[3])), 0, 1, 0, -math.sin(math.rad(w[3])), 0, math.cos(math.rad(w[3])) }, size = { 0.54, 0.54, 3.1 }, color = { 0.49, 0.41, 0.26 } }) end
local set = V.set
for _, l in S.list do table.insert(V.list, l) end
for i = 0, 2 do set["Bamboo" .. i] = { "Bamboo" .. i, "Leaves" .. i } end
fs.writeFile("/tmp/kakoi.json", net.encode("json", { parts = parts, wood = {}, mesh = V.mesh, set = set, list = V.list, lights = S.lights, clear = V.clear, corr = V.corr, solid = V.solid, grow = V.grow }))
if bad > 0 then error("不合格") end
