-- lune run tests/nagare.luau （rbx フォルダで）。陽子の髪の流れが、利用者の決めた動画（tools/yoko_kami_douga.py）と同じ動きか
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local V, CF = roblox.Vector3, roblox.CFrame
local function load(p: string, env: any): any return luau.load(luau.compile(fs.readFile(p), { optimizationLevel = 2 }), { debugName = p, environment = env, injectGlobals = true, codegenEnabled = true })() end
local bad, n = 0, 0
local function ok(v: boolean, msg: string) n += 1; if not v then bad += 1; print("  ✗", msg) end end
local SK = require("@lune/process").env.SKIN and "_" .. require("@lune/process").env.SKIN or "" -- 着せ替えの表を調べる時：SKIN=yoko_kitsune
local D = load("src/shared/Nagares" .. SK .. ".luau", {})
local shared = { Nagares = "data", WaitForChild = function(s) return s end, FindFirstChild = function() return nil end }
local N = load("src/client/Nagare.luau", { Vector3 = V, CFrame = CF, game = { GetService = function() return shared end }, require = function() return D end })
local ref = serde.decode("json", fs.readFile("tests/nagare_ref" .. SK .. ".json"))
local m = 3.4 -- 1m の stud。大きさによらず同じ形になるかも見るため、切りの悪い値
local u = m / D.unit
local function pos(p) return V.new(-p[1], p[3], p[2]) * u end
local rest = { Chest = V.new(0, 1.2 * m, 0), Neck = pos(D.joint.Neck), Head = pos(D.joint.Head) }
local function turn(b) -- 設計図の向き（x=左, y=後ろ, z=上）→ ゲームの向き
	local S = { { -1, 0, 0 }, { 0, 0, 1 }, { 0, 1, 0 } }
	local r = {}
	for i = 1, 3 do for j = 1, 3 do
		local q = 0
		for a = 1, 3 do for c = 1, 3 do q += S[i][a] * b[(a - 1) * 3 + c] * S[j][c] end end
		table.insert(r, q)
	end end
	local p = pos({ b[10], b[11], b[12] })
	return CF.new(p.X, p.Y, p.Z, table.unpack(r))
end
local function play(rate: number): (number, number, number, number)
	local h = N.new(rest, m)
	local worst, sum, c, time, off = 0, 0, 0, 0, 0
	for f = 1, #ref.frame do
		local r, prev = ref.frame[f], ref.frame[math.max(1, f - 1)]
		for s = 1, rate do
			local pose, last = {}, {}
			for i, k in { "Chest", "Neck", "Head" } do pose[k] = turn(prev.b[i]):Lerp(turn(r.b[i]), s / rate) end
			pose.Chest *= CF.new(rest.Chest)
			local t = os.clock()
			h:step(1 / 30 / rate, CF.new(5, 2, -9), function(k) return pose[k] end, function(k, w) last[k] = w end, V.new(-r.v[1], r.v[3], r.v[2]) * m)
			time += os.clock() - t
		end
		if r.x then for i, k in ref.name do
			local e = (h.by[k].x - pos(r.x[i])).Magnitude / u
			if e > worst then worst = e end
			if e > 1 then off += 1 end
			sum += e; c += 1
		end end
	end
	return worst, sum / c, time / (#ref.frame * rate) * 1000, off / c
end
local a, b, t, w = play(1)
print(string.format("動画との差（設計図の単位。5.3 で 1cm） 最大 %.2f 平均 %.3f 1を超えた割合 %.4f  1回 %.2f ms", a, b, w, t))
-- 束の先が襟のふちに触れた瞬間だけは、数の丸めの差で一時ずれて、すぐ戻る（元の式どうしでも起きる）。その割合を見る
ok(a < 16 and b < 0.1 and w < 0.01, "動画と同じ動きになっていない")
local a2, b2, t2 = play(2)
print(string.format("毎秒60回で動かした時 最大 %.2f 平均 %.3f  1回 %.2f ms", a2, b2, t2))
ok(b2 < 4, "毎秒60回で、動きが変わりすぎる")
-- 乱れた動き：回避の宙返り・急な向き替え・瞬間移動・長い間・止めている間
do
	local h = N.new(rest, m)
	local r = CF.new(0, 0, 0)
	for f = 1, 900 do
		local q = f / 60
		local dt = f % 97 == 0 and 0.4 or f % 41 == 0 and 0 or 1 / 60
		if f % 150 == 0 then r = CF.new(f * 3, 4, 0) end
		r *= CF.new(0, math.sin(q * 5) * 0.2, -0.6) * CF.Angles(0, f % 60 == 0 and math.pi or 0, 0)
		local flip = CF.Angles(f % 200 < 40 and (f % 200) / 40 * -2 * math.pi or 0, 0, 0)
		local pose = { Chest = flip * CF.new(rest.Chest), Neck = flip * CF.new(rest.Neck), Head = flip * CF.new(rest.Head) * CF.Angles(math.sin(q * 9), math.sin(q * 7), 0) }
		local fine, count = true, 0
		h:step(dt, r, function(k) return pose[k] end, function(k, w) count += 1; local p = w.Position; if p ~= p or (p - pose.Head.Position).Magnitude > m * 0.9 then fine = false end end)
		ok(fine and count == #D.bones, "乱れた動き " .. f)
	end
	for _, o in h.list do ok(math.abs((o.x - o.p).Magnitude / o.l - 1) < 0.2, o.name .. " の長さ") end
end
print(n .. " 項目  不合格 " .. bad)
if bad > 0 then error("不合格") end
