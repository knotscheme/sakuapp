--!strict
-- 書き出した動きを読む。値は骨ごとに int16×7（位置 1/4000m ×3、四元数 ×4）
local Lib = {}
local MAP = table.create(256, 0)
do
	local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do MAP[string.byte(s, i) + 1] = i - 1 end
end
function Lib.decode(s: string): buffer
	local n = #s
	local pad = string.sub(s, -2) == "==" and 2 or string.sub(s, -1) == "=" and 1 or 0
	local size = n // 4 * 3 - pad
	local b = buffer.create(size + 3)
	local o = 0
	for i = 1, n, 4 do
		local a, c, d, e = string.byte(s, i, i + 3)
		local v = MAP[a + 1] * 262144 + MAP[c + 1] * 4096 + MAP[d + 1] * 64 + MAP[e + 1]
		buffer.writeu8(b, o, v // 65536)
		buffer.writeu8(b, o + 1, v // 256 % 256)
		buffer.writeu8(b, o + 2, v % 256)
		o += 3
	end
	return b
end
-- 骨 i（1から）の、時刻 f コマ目の位置と四元数
function Lib.read(b: buffer, count: number, n: number, loop: boolean, f: number, i: number): (number, number, number, number, number, number, number)
	local f0 = math.floor(f)
	local u = f - f0
	local f1 = f0 + 1
	if loop then f0 %= n; f1 %= n else f0 = math.clamp(f0, 0, n - 1); f1 = math.clamp(f1, 0, n - 1) end
	local a, c = (f0 * count + i - 1) * 14, (f1 * count + i - 1) * 14
	local r = buffer.readi16
	local v = 1 - u
	local qx, qy, qz, qw = r(b, c + 6), r(b, c + 8), r(b, c + 10), r(b, c + 12)
	local px, py, pz, pw = r(b, a + 6), r(b, a + 8), r(b, a + 10), r(b, a + 12)
	if px * qx + py * qy + pz * qz + pw * qw < 0 then qx, qy, qz, qw = -qx, -qy, -qz, -qw end
	local x, y, z, w = px * v + qx * u, py * v + qy * u, pz * v + qz * u, pw * v + qw * u
	local l = 1 / math.sqrt(x * x + y * y + z * z + w * w)
	return (r(b, a) * v + r(b, c) * u) / 4000, (r(b, a + 2) * v + r(b, c + 2) * u) / 4000, (r(b, a + 4) * v + r(b, c + 4) * u) / 4000, x * l, y * l, z * l, w * l
end
return Lib
