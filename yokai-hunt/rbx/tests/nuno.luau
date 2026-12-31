-- lune run tests/nuno.luau （rbx フォルダで）。陽子のスカートとスカーフが、tools/yoko_nuno.py と同じ動きか
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local V, CF = roblox.Vector3, roblox.CFrame
local function load(p: string, env: any): any return luau.load(luau.compile(fs.readFile(p), { optimizationLevel = 2 }), { debugName = p, environment = env, injectGlobals = true, codegenEnabled = true })() end
local bad, n = 0, 0
local function ok(v: boolean, msg: string) n += 1; if not v then bad += 1; if bad < 20 then print("  ✗", msg) end end end
local SK = require("@lune/process").env.SKIN and "_" .. require("@lune/process").env.SKIN or "" -- 着せ替えの表を調べる時：SKIN=yoko_kitsune
local D = load("src/shared/Nunos" .. SK .. ".luau", {})
local shared = { Nunos = "data", WaitForChild = function(s) return s end, FindFirstChild = function() return nil end }
local function wrap() local src = "local game, require, Vector3, CFrame = ...\n" .. fs.readFile("src/client/Nuno.luau"); return luau.load(luau.compile(src, { optimizationLevel = 2 }), { debugName = "nuno", codegenEnabled = true })({ GetService = function() return shared end }, function() return D end, V, CF) end
local M = wrap()
local ref = serde.decode("json", fs.readFile("tests/nuno_ref" .. SK .. ".json"))
local m = 3.4
local u = m / D.unit
local S = CF.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
local function turn(b, noise: number?) local p = V.new(-b[10], b[12], b[11]) * u; return CF.new(p) * (S * CF.new(0, 0, 0, table.unpack(b, 1, 9)) * S) end
local time, times = 0, 0
for _, c in ref.clip do
	local h = M.new(nil, m)
	local worst, sum, k, off, deg = 0, 0, 0, 0, 0
	for _, r in c.frame do
		local pose, got = {}, {}
		for i, b in ref.bones do pose[b] = turn(r.b[i]) end
		local t = os.clock()
		h:step(1 / 30, CF.new(5, 2, -9), function(q) return pose[q] end, function(q, w) got[q] = w end, V.new(table.unpack(r.v)))
		time += os.clock() - t; times += 1
		if type(r.x) == "table" then for i, q in ref.names do
			local w = turn(r.x[i])
			local e = (got[q].Position - w.Position).Magnitude / u
			worst = math.max(worst, e); sum += e; k += 1
			if e > 3 then off += 1 end
			local _, a = (got[q].Rotation:Inverse() * w.Rotation):ToAxisAngle()
			deg = math.max(deg, math.deg(math.abs(a)))
		end end
	end
	print(string.format("%-8s 差（5.3 で 1cm） 最大 %.2f 平均 %.3f  3を超えた割合 %.4f  回りの差 最大 %.1f度", c.name, worst, sum / k, off / k, deg))
	ok(sum / k < 0.5 and off / k < 0.02, c.name .. " が同じ動きになっていない")
end
print(string.format("1回 %.2f ms（毎秒30回ぶん）", time / times * 1000))
-- 乱れた動き：急な向き替え・瞬間移動・長い間・止めている間・宙返り
do
	local h, f0 = M.new(nil, m), ref.clip[1].frame
	local r = CF.new(0, 0, 0)
	for f = 1, 600 do
		local dt = f % 97 == 0 and 0.4 or f % 41 == 0 and 0 or 1 / 60
		if f % 150 == 0 then r = CF.new(f * 3, 4, 0) end
		r *= CF.new(0, 0, -0.3) * CF.Angles(0, f % 60 == 0 and math.pi or 0.02, 0)
		local flip = CF.new(0, 3, 0) * CF.Angles(f % 200 < 40 and (f % 200) / 40 * -2 * math.pi or 0, 0, 0) * CF.new(0, -3, 0)
		local pose, count, fine = {}, 0, true
		for i, b in ref.bones do pose[b] = flip * turn(f0[f % #f0 + 1].b[i]) end
		h:step(dt, r, function(q) return pose[q] end, function(_, w) count += 1; local p = w.Position; if p ~= p or (p - pose.Hips.Position).Magnitude > m * 1.2 then fine = false end end)
		ok(fine and count == #ref.names, "乱れた動き " .. f)
	end
end
print(n .. " 項目  不合格 " .. bad)
if bad > 0 then error("不合格") end
