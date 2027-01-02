--!strict
-- 百灯の塔を、里に建てる。門の正面、通りの突き当たりにそびえる（里に着いた人が、最初に見る物）。lay() を呼ぶと、里の地図に足される
-- 部品は stage40（塔）と、里の物（篝火・敷石・竹・灯籠）だけ。単位 m
local C = require(script.Parent:WaitForChild("Config")) :: any
local X, Y, K = 0, -56, 1.18 -- 真ん中と、大きさ
local S: any = { at = { X, Y }, k = K, tiers = 12, list = {}, tower = {}, solid = {}, lights = {}, hi = {} }
local function T(n: string, x: number, y: number, z: number, yaw: number, s: number) table.insert(S.tower, { n, X - x * K, Y - y * K, z * K, yaw, 0, s * K }) end -- 塔の中の座標。正面（-y）を、里の方（+y）へ向ける
T("Dai40", 0, 0, 0, 180, 1)
-- 層と、軒に下がる百の灯。一つの層に八つ。越えた階の数だけ、下から順に灯る
local z, s = 6.69, 1.0
local eave, half = 5.39, 7.5 -- 一番下の屋根の、軒の高さと、真ん中から角まで
for i = 1, S.tiers do
	local e, h, g = eave, half, 0.62 * (i == 1 and 1 or s ^ 0.5)
	for _, q in { { -1, -1 }, { 1, -1 }, { -0.36, -1 }, { 0.36, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } } do
		local corner = math.abs(q[1]) == 1 and math.abs(q[2]) == 1
		local a, b = q[1] * (h - (math.abs(q[1]) == 1 and 0.28 or 0)), q[2] * (h - (math.abs(q[2]) == 1 and 0.28 or 0))
		table.insert(S.hi, { X - a * K, Y - b * K, (e + (corner and 0.42 or 0) - 2.06 * g) * K, 0, g * K })
	end
	T("Kai40", 0, 0, z, 180, s)
	eave, half = z + 3.38 * s, 6.5 * s
	z += 4.55 * s
	s *= 0.955
end
for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do table.insert(S.hi, { X - q[1] * (half - 0.28) * K, Y - q[2] * (half - 0.28) * K, (eave + 0.4 - 0.75) * K, 0, 0.36 * K }) end
S.top = z * K
-- 塔の前：石畳の庭と、両わきの灯り
local F = Y + (6.8 + 2.9) * K -- 石段の下り口
S.door = { X, F + 1.2 } -- 「登る」を選ぶ所
for _, q in { -1, 1 } do
	table.insert(S.tower, { "Ishi40", X + q * 4.4, F + 0.6, 0, 180, 0, 1.15 }); table.insert(S.solid, { X + q * 4.4, F + 0.6, 0, 1.2, 1.2, 3 }); table.insert(S.lights, { X + q * 4.4, F + 0.9, 2.5, 26, 1.8 })
	for i, y in { -29.5, -35.5, -41.0 } do
		local x = q * (i == 3 and 7.4 or 4.3)
		table.insert(S.list, { "Kagari", x, y, 0, i * 40, 0, 1.1 }); table.insert(S.solid, { x, y, 0, 0.6, 0.6, 1.3 }); table.insert(S.lights, { x, y, 1.9, 26, 1.9 })
	end
	table.insert(S.list, { "Saku", q * 6.1, -32.4, 0, 70 * q, 0, 1 }); table.insert(S.solid, { q * 6.1, -32.4, 70 * q, 3.2, 0.3, 1.3 })
	table.insert(S.list, { "Saku", q * 9.0, -38.6, 0, 48 * q, 0, 1 }); table.insert(S.solid, { q * 9.0, -38.6, 48 * q, 3.2, 0.3, 1.3 })
end
table.insert(S.lights, { X, Y + 6.6 * K, 4.2, 34, 2.2 }) -- 口の上
for i = 0, 2 do table.insert(S.list, { "Street", 0, -31 - i * 5.2, 0.006 + i * 0.004, 0, 0, 1 }) end
for r = 0, 18 do -- 敷石。門から石段まで、途切れずに続く
	local y = -24.6 - r * 1.0
	if y < F + 0.5 then break end
	for c = -2, 2 do local k = (r * 5 + c * 3) % 7; table.insert(S.list, { "Slab" .. k % 3, c * 0.92 + (r % 2) * 0.35 - 0.17, y + (k - 3) * 0.02, -0.045 + k * 0.003, k * 2 - 6, 0, 1.12 }) end
end
table.insert(S.solid, { X, Y, 0, 13.6 * K, 13.6 * K, 9 })
S.clear = { { 0, -38.6, 5.6 } }
S.corr = { { 0, -23, 0, F + 1.2, 2.6 } } -- 門をくぐって、塔の前へ
for i = 0, 63 do -- 塔のまわりの竹やぶ。正面は空ける
	local k = i * 5 % 7
	local a = math.rad(-90 + (i / 63 - 0.5) * 262)
	local d = 13.2 + k * 1.35
	table.insert(S.list, { "Bamboo" .. i % 3, X + math.cos(a) * d * 1.05, Y + math.sin(a) * d, -0.05, i * 53 % 360, (k - 3) * 1.3, 0.95 + k * 0.05 })
end
-- 越えた階の数だけ灯る
function S.lit(floor: number): number return math.clamp(math.floor(floor), 0, #S.hi) end
local laid = false
function S.lay(V: any)
	if laid or not C.tou then return end
	laid = true
	for i = #V.list, 1, -1 do -- 塔と、門からの道と、そこから見上げる空にかかる竹を抜く
		local l = V.list[i]
		local w = 7.5 + math.max(0, -28 - l[3]) * 0.5
		if string.find(l[1], "^Bamboo") and l[3] < -24 and (math.abs(l[2]) < w or (l[2] - X) ^ 2 + (l[3] - Y) ^ 2 < 12.5 ^ 2) then table.remove(V.list, i) end
	end
	for _, k in { "clear", "corr", "solid" } do for _, q in S[k] do table.insert(V[k], q) end end
end
return S
