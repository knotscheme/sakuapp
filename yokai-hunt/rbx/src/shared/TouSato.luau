--!strict
-- 百灯の塔を、里に建てる。門の先は物語の入口なので、空けておく。門の手前で右へ分かれる専用の参道の先、右手の竹やぶの上にそびえる。lay() を呼ぶと、里の地図に足される
-- 部品は stage40（塔）・stage41（打ち直しの社）と、里の物（篝火・敷石・竹・灯籠）だけ。単位 m
local C = require(script.Parent:WaitForChild("Config")) :: any
local X, Y, K = -27, -43, 1.18 -- 真ん中と、大きさ
local A = -35 -- 正面の向き（度）。参道の方を向く
local ca, sa = math.cos(math.rad(A)), math.sin(math.rad(A))
local function P(u: number, v: number): (number, number) return X + u * ca - v * sa, Y + u * sa + v * ca end -- 塔から見て、横 u、正面へ v
local function put(l: any, n: string, u: number, v: number, z: number, yaw: number, tilt: number, s: number) local x, y = P(u, v); table.insert(l, { n, x, y, z, yaw + A, tilt, s }) end
local S: any = { at = { X, Y }, k = K, tiers = 12, list = {}, tower = {}, miya = {}, solid = {}, lights = {}, fires = {}, hi = {}, clear = {}, corr = {} }
local function T(n: string, x: number, y: number, z: number, yaw: number, s: number) put(S.tower, n, -x * K, -y * K, z * K, yaw, 0, s * K) end -- 塔の中の座標。正面（-y）を、里の方（+y）へ向ける
T("Dai40", 0, 0, 0, 180, 1)
-- 層と、軒に下がる百の灯。一つの層に八つ。越えた階の数だけ、下から順に灯る
local z, s = 6.69, 1.0
local eave, half = 5.39, 7.5 -- 一番下の屋根の、軒の高さと、真ん中から角まで
for i = 1, S.tiers do
	local e, h, g = eave, half, 0.62 * (i == 1 and 1 or s ^ 0.5)
	for _, q in { { -1, -1 }, { 1, -1 }, { -0.36, -1 }, { 0.36, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } } do
		local corner = math.abs(q[1]) == 1 and math.abs(q[2]) == 1
		local a, b = q[1] * (h - (math.abs(q[1]) == 1 and 0.28 or 0)), q[2] * (h - (math.abs(q[2]) == 1 and 0.28 or 0))
		local hx, hy = P(-a * K, -b * K); table.insert(S.hi, { hx, hy, (e + (corner and 0.42 or 0) - 2.06 * g) * K, A, g * K })
	end
	T("Kai40", 0, 0, z, 180, s)
	eave, half = z + 3.38 * s, 6.5 * s
	z += 4.55 * s
	s *= 0.955
end
for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do local hx, hy = P(-q[1] * (half - 0.28) * K, -q[2] * (half - 0.28) * K); table.insert(S.hi, { hx, hy, (eave + 0.4 - 0.75) * K, A, 0.36 * K }) end
S.top = z * K
-- 塔の前：石畳の庭と、参道
local F = (6.8 + 2.9) * K -- 石段の下り口（塔の真ん中から）
local dx, dy = P(0, F + 1.2)
S.door = { dx, dy } -- 「登る」を選ぶ所
local road = { { -1.6, -21.6 }, { -11.5, -21.9 }, { dx, dy } } -- 参道：通りから門の手前で分かれ、囲いの端を回って、石段の前へ
local function lamp(x: number, y: number, yaw: number)
	table.insert(S.list, { "Kagari", x, y, 0, yaw, 0, 1.1 }); table.insert(S.fires, { x, y, 1.36 }); table.insert(S.solid, { x, y, 0, 0.6, 0.6, 1.3 }); table.insert(S.lights, { x, y, 1.9, 26, 1.9 })
end
for _, q in { -1, 1 } do
	put(S.tower, "Ishi40", q * 4.4, F + 0.6, 0, 180, 0, 1.15)
	local x, y = P(q * 4.4, F + 0.6)
	table.insert(S.solid, { x, y, A, 1.2, 1.2, 3 }); x, y = P(q * 4.4, F + 0.9); table.insert(S.lights, { x, y, 2.5, 26, 1.8 })
	x, y = P(q * 3.0, F + 6.5); lamp(x, y, q * 40)
end
lamp(-9.0, -19.9, 20); lamp(-13.6, -20.6, 70)
do local x, y = P(0, 6.6 * K); table.insert(S.lights, { x, y, 4.2, 34, 2.2 }) end -- 口の上
local n = 0
for i = 1, #road - 1 do -- 土の道と、敷石
	local a, b = road[i], road[i + 1]
	local vx, vy = b[1] - a[1], b[2] - a[2]
	local len = math.sqrt(vx * vx + vy * vy)
	vx /= len; vy /= len
	local yaw = math.deg(math.atan2(vy, vx)) - 90
	for d = 0, len, 0.95 do
		n += 1
		for c = -1, 1 do
			local k = (n * 5 + c * 3) % 7
			local w = c * 0.9 + (n % 2) * 0.3 - 0.15
			table.insert(S.list, { "Slab" .. k % 3, a[1] + vx * d - vy * w, a[2] + vy * d + vx * w, -0.045 + k * 0.003, yaw + k * 2 - 6, 0, 1.12 })
		end
	end
	table.insert(S.corr, { a[1], a[2], b[1], b[2], i == 1 and 1.6 or 2.3 })
end
do -- 石段の前の庭
	for v = 0, 5 do for u = -3, 3 do local k = (v * 5 + u * 3) % 7; put(S.list, "Slab" .. k % 3, u * 0.92 + (v % 2) * 0.35 - 0.17, F + 0.4 + v, -0.045 + k * 0.003, k * 2 - 6, 0, 1.12) end end
	local x, y = P(0, F + 3.4); table.insert(S.clear, { x, y, 4.2 })
end
table.insert(S.solid, { X, Y, A, 13.6 * K, 13.6 * K, 9 })
for i = 0, 63 do -- 塔のまわりの竹やぶ。正面は空ける
	local k = i * 5 % 7
	local a = math.rad(-90 + (i / 63 - 0.5) * 250)
	local d = 13.2 + k * 1.1
	local u, v = math.cos(a) * d * 1.05, math.sin(a) * d
	if u < -5 and v > F - 4 then continue end -- 社の前
	put(S.list, "Bamboo" .. i % 3, u, v, -0.05, i * 53 % 360, (k - 3) * 1.3, 0.95 + k * 0.05)
end
do -- 打ち直しの社（部品は stage41）。庭の左手に、庭の方を向いて建つ。壇の上、石段の際に、巫女が立つ
	local U, V0, Z = -9.4, F + 3.2, 0.78 -- 社の真ん中と、壇の高さ
	local function W(n: string, a: number, b: number, z: number, yaw: number) put(S.miya, n, U + b, V0 + a, z, 90 + yaw, 0, 1) end -- 社の中：a は社から見て左へ、b は正面へ
	local function spot(a: number, b: number): (number, number) return P(U + b, V0 + a) end
	for _, n in { "Dan41", "Yane41", "Shime41" } do W(n, 0, 0, 0, 0) end
	W("Dai41", 0, -0.55, Z, 0); W("Hachi41", 0, -0.55, Z + 0.885, 0); W("Kake41", -0.62, 0.62, Z, 0); W("Kana41", 1.25, 0.95, Z, 70); W("Zen41", -1.95, 0.55, Z, 82)
	for _, a in { -1, 1 } do for _, b in { -1, 1 } do W("Cho41", a * 3.15, b * 2.45, Z + 2.73, 0) end end
	for _, a in { -1, 1 } do
		W("Kago41", a * 2.1, 3.95, 0, a * 25)
		local x, y = spot(a * 2.1, 3.95); table.insert(S.solid, { x, y, 0, 0.5, 0.5, 1.5 }); table.insert(S.fires, { x, y, 1.2 })
	end
	local x, y = spot(0, -0.55); table.insert(S.fires, { x, y, Z + 1.2 })
	x, y = spot(0, 0.9); table.insert(S.lights, { x, y, Z + 2.5, 20, 1.5 })
	x, y = spot(0, 0); table.insert(S.solid, { x, y, A, 5.1, 6.5, 2.2 })
	S.yard = { x, y }
	x, y = spot(0, 3.05); table.insert(S.solid, { x, y, A, 1.15, 2.9, 1.4 })
	local mx, my = spot(0.15, 2.05); local lx, ly = spot(0.15, 5)
	S.miko = { mx, my, lx, ly, Z } -- 立つ所、見る方、足もとの高さ
	x, y = spot(0, 4.3); S.ask = { x, y } -- 話しかける所
	x, y = spot(0, 5.5); table.insert(S.clear, { x, y, 2.4 })
end
-- 越えた階の数だけ灯る
function S.lit(floor: number): number return math.clamp(math.floor(floor), 0, #S.hi) end
local laid = false
function S.lay(V: any)
	if laid or not C.tou then return end
	laid = true
	local sx, sy = 0, 3 -- 里に着いた所。ここから塔が見えるように、手前の竹を抜く
	local function off(x: number, y: number, ax: number, ay: number, bx: number, by: number): number
		local vx, vy = bx - ax, by - ay
		local k = math.clamp(((x - ax) * vx + (y - ay) * vy) / (vx * vx + vy * vy), 0, 1)
		return math.sqrt((x - ax - vx * k) ^ 2 + (y - ay - vy * k) ^ 2)
	end
	for i = #V.list, 1, -1 do -- 塔と参道にかかる物を、どける
		local l = V.list[i]
		local x, y = l[2], l[3]
		if string.find(l[1], "^Bamboo") then
			local way = 9
			for _, c in S.corr do way = math.min(way, off(x, y, c[1], c[2], c[3], c[4])) end
			if way < 3.6 or (x - X) ^ 2 + (y - Y) ^ 2 < 12.5 ^ 2 or y < -12 and off(x, y, sx, sy, X, Y) < 5.5 then table.remove(V.list, i) end
		elseif l[1] == "Logs" and x < 0 and y < -19 or l[1] == "Kagari" and x < -4 and y < -21 or l[1] == "RockB" and x < 0 and y < -19 then table.remove(V.list, i) end
	end
	for i = #V.list, 1, -1 do local l = V.list[i]; if string.find(l[1], "^Bamboo") and ((l[2] - S.yard[1]) ^ 2 + (l[3] - S.yard[2]) ^ 2 < 5.4 ^ 2 or off(l[2], l[3], S.yard[1], S.yard[2], S.ask[1], S.ask[2]) < 4.4) then table.remove(V.list, i) end end
	for i = #V.fires, 1, -1 do local q = V.fires[i]; if q[1] < -4 and q[1] > -8 and q[2] < -21 and q[2] > -23.5 then table.remove(V.fires, i) end end
	for i = #V.solid, 1, -1 do local q = V.solid[i]; if q[1] < -4 and q[1] > -8 and q[2] < -19.4 and q[2] > -23.5 then table.remove(V.solid, i) end end
	for _, k in { "clear", "corr", "solid", "lights", "fires" } do for _, q in S[k] do table.insert(V[k], q) end end
end
return S
