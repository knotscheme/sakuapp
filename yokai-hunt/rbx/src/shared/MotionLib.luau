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
-- 小さく詰めた動き（tools/yoko_dasu.py）を、上と同じ並びに戻す。持っているのは骨の回りと、腰・刀・鞘の位置だけ。ほかの位置は骨の長さから出す
local ROW, ROOT2 = 213, math.sqrt(2)
function Lib.open(raw: any, info: any): buffer
	if not raw.fk then return Lib.decode(raw.data) end
	local src, names = Lib.decode(raw.fk), info.names
	local count, r16 = #names, buffer.readi16
	local out = buffer.create(raw.n * count * 14)
	local at: { [string]: number } = {}
	for i, n in names do at[n] = i end
	local pos = { [at.Hips] = 186, [at.Weapon] = 192, [at.Saya] = 198 }
	local elbow = { [at.ElbowL] = 204, [at.ElbowR] = 207 }
	local X: { CFrame } = table.create(count, CFrame.identity)
	local turns = count - 2 -- 最後の二つ（指の度合いを入れる骨）は、回りを持たない
	local v = { 0, 0, 0, 0 }
	for f = 0, raw.n - 1 do
		local row = f * ROW
		for i = 1, count do
			local x, y, z, w
			local up = info.up[i]
			if i <= turns then
				local o = row + (i - 1) * 6
				local a, b, c = buffer.readu16(src, o), buffer.readu16(src, o + 2), buffer.readu16(src, o + 4)
				local big = a // 32768 + b // 32768 * 2 -- 書かなかった、一番大きい成分の番号
				a, b, c = (a % 32768 / 16383 - 1) / ROOT2, (b % 32768 / 16383 - 1) / ROOT2, (c / 16383 - 1) / ROOT2
				local d = math.sqrt(math.max(0, 1 - a * a - b * b - c * c))
				if big == 0 then x, y, z, w = d, a, b, c elseif big == 1 then x, y, z, w = a, d, b, c elseif big == 2 then x, y, z, w = a, b, d, c else x, y, z, w = a, b, c, d end
			else
				local h = (f * count + at.HandL - 1) * 14 + 6
				x, y, z, w = r16(out, h) / 32767, r16(out, h + 2) / 32767, r16(out, h + 4) / 32767, r16(out, h + 6) / 32767
			end
			local p: Vector3
			if pos[i] then
				local o = row + pos[i]
				p = Vector3.new(r16(src, o), r16(src, o + 2), r16(src, o + 4)) / 4000
			elseif elbow[i] then
				local o = row + elbow[i]
				p = X[up].Position + Vector3.new(buffer.readi8(src, o), buffer.readi8(src, o + 1), buffer.readi8(src, o + 2)) / info.elbow
			elseif i == count then
				local o = row + 210
				p = X[i - 1] * (Vector3.new(-buffer.readu8(src, o), buffer.readu8(src, o + 1), buffer.readu8(src, o + 2)) / 2550)
			else
				local k = info.off[i]
				p = X[up] * Vector3.new(k[1], k[2], k[3])
			end
			X[i] = CFrame.new(p.X, p.Y, p.Z, x, y, z, w)
			local o = (f * count + i - 1) * 14
			v[1], v[2], v[3], v[4] = x, y, z, w
			buffer.writei16(out, o, math.round(p.X * 4000))
			buffer.writei16(out, o + 2, math.round(p.Y * 4000))
			buffer.writei16(out, o + 4, math.round(p.Z * 4000))
			for j = 1, 4 do buffer.writei16(out, o + 4 + j * 2, math.round(v[j] * 32767)) end
		end
	end
	return out
end
return Lib
