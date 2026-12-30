-- 攻略wikiの地図の元：歩ける範囲・障害物・置物・仕掛けの座標を書き出す: cd rbx && lune run tests/maps.luau <出力.json>
local fs, lu, serde, pr = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local function load(n: string): any
	return lu.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { require = function(x) return load(x) end, script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) } } :: any })()
end
local o = {}
for _, n in { "Village", "Arena", "Path", "Stage2", "Stage3", "Stage4", "Stage5", "Stage6", "Stage7", "Stage8" } do
	local d = load(n)
	local pt = {}
	for k, p in d.pt or {} do pt[k] = { p[1], p[2], p[3] } end
	local set = {}
	for k, l in d.set or {} do set[k] = {}; for _, m in l do if d.mesh[m] then table.insert(set[k], d.mesh[m]) end end end
	o[n] = { clear = d.clear, corr = d.corr, solid = d.solid, list = d.list, pt = pt, npc = d.npc, set = set, mesh = d.mesh, forks = d.forks, marks = d.marks, shima = d.shima }
end
if type(o.Arena.list) ~= "table" then o.Arena.list = load("Arena") end -- ボスの広場は、置物の並びだけの表
fs.writeFile(pr.args[1], serde.encode("json", o))
