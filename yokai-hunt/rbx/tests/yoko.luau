-- lune run tests/yoko.luau （rbx フォルダで）。陽子：小さく詰めた動きが、元の動き（tools/yoko_ugoki.py）と同じ姿勢に戻るか
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local env = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame }
local function load(p: string): any return luau.load(luau.compile(fs.readFile(p), { optimizationLevel = 2 }), { debugName = p, environment = env, injectGlobals = true, codegenEnabled = true })() end
local bad, n = 0, 0
local function ok(v: boolean, msg: string) n += 1; if not v then bad += 1; print("  ✗", msg) end end
local DIR = "src/shared/Motion/yoko/"
local Lib, info = load("src/shared/MotionLib.luau"), load(DIR .. "init.luau")
local ref = serde.decode("json", fs.readFile("tests/yoko_motion_ref.json"))
local at = {}
for i, k in info.names do at[k] = i end
ok(#info.names == #ref.names, "骨の数")
local far, turn = 0, 0
for name, frames in ref.clip do
	local raw = load(DIR .. name .. ".luau")
	local b = Lib.open(raw, info)
	for f, rows in frames do
		for i, r in rows do
			local x, y, z, qx, qy, qz, qw = Lib.read(b, #info.names, raw.n, raw.loop, tonumber(f) :: number, i)
			local e = math.sqrt((x * 4000 - r[1]) ^ 2 + (y * 4000 - r[2]) ^ 2 + (z * 4000 - r[3]) ^ 2) / 4
			local g = 0
			if i <= #info.names - 2 then 
				-- 差の長さから角度を出す（内積からだと、丸めだけで0.7度に見える）
				local l = math.sqrt(r[4] ^ 2 + r[5] ^ 2 + r[6] ^ 2 + r[7] ^ 2) * (qx * r[4] + qy * r[5] + qz * r[6] + qw * r[7] < 0 and -1 or 1)
				g = math.deg(4 * math.asin(math.min(1, math.sqrt((qx - r[4] / l) ^ 2 + (qy - r[5] / l) ^ 2 + (qz - r[6] / l) ^ 2 + (qw - r[7] / l) ^ 2) / 2)))
			end
			if i < #info.names then far = math.max(far, e) end
			turn = math.max(turn, g)
			ok(g < 0.05 and (i == #info.names or e < 2.5), `{name} {f} {info.names[i]} 位置 {e}mm 回り {g}度`)
		end
	end
end
-- 全部の動きが開けるか。骨の長さが、途中で変わらないか
local time, most, files = 0, 0, 0
for _, f in fs.readDir(DIR) do
	if f == "init.luau" then continue end
	local raw = load(DIR .. f)
	local t = os.clock()
	local b = Lib.open(raw, info)
	t = os.clock() - t
	time += t; most = math.max(most, t); files += 1
	ok(#raw.root == raw.n * 2 or #raw.root == raw.n * 3 or #raw.root > 0, f .. " の体の進み")
	for fr = 0, raw.n - 1, 3 do for _, k in { "Forearm", "Hand", "Shin", "Foot" } do for _, s in { "L", "R" } do
		local i = at[k .. s]
		local x, y, z = Lib.read(b, #info.names, raw.n, raw.loop, fr, i)
		local a, c, d = Lib.read(b, #info.names, raw.n, raw.loop, fr, info.up[i])
		local o = info.off[i]
		local l = math.sqrt((x - a) ^ 2 + (y - c) ^ 2 + (z - d) ^ 2) - math.sqrt(o[1] ^ 2 + o[2] ^ 2 + o[3] ^ 2)
		ok(math.abs(l) < 0.001, `{f} {fr} {k}{s} の長さ {l * 1000}mm`)
	end end end
end
print(`動き {files}　元との差 位置 {string.format("%.2f", far)}mm 回り {string.format("%.2f", turn)}度　開く時間 平均 {string.format("%.1f", time / files * 1000)}ms 最大 {string.format("%.1f", most * 1000)}ms`)
print(`{n} 項目 不合格 {bad}`)
if bad > 0 then require("@lune/process").exit(1) end
