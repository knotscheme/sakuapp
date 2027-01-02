--!strict
-- 序章「白い着物」の舞台。新しい模型は無い。里と一章の部品を並べただけ（{ 部品, x, y(奥), z, 向き, 傾き, 大きさ }。m・度）
-- 竹林の道 → 刀の落ちていた所 → 戦う広場 → 六つの提灯の門 → 祠
local Shared = script.Parent
local Rules = require(Shared.Rules) :: any
local D: any = {
	clear = { { 0, -36, 9 }, { 0, -17.5, 4 }, { 0, -1, 4 } },
	corr = { { 0, -72, 0, -40, 2.6 }, { 0, -36, 0, -1, 2.3 } },
	high = { { -200, 0 }, { 200, 0 } },
	pt = { katana = { 0, -49.5 }, akari = { 1.9, -48.4 }, hiro = { 0, -36 }, mon = { 0, -14.9 }, hokora = { 0, 3.6 }, owari = { 0, -1.6 } },
	light = { { 1.9, -48.4, 1.3, 15, 1.5 }, { -2.5, -61, 1.4, 9, 0.7 }, { -2.2, -3.4, 1.4, 9, 0.9 }, { 2.2, -3.4, 1.4, 9, 0.9 } },
	solid = { { 0, -30, -1, 0, 0, 120, 140, 2, "Floor" }, { 0, 3.8, 1.2, 0, 0, 2.8, 2.6, 2.4, "Block" } },
	list = {},
	-- 門の六つの提灯。x, 名（白紙は空）。灯るのは、白紙の一つだけ
	hi = { { -2.0, "弥助" }, { -1.2, "円慶" }, { -0.4, "小夜" }, { 0.4, "" }, { 1.2, "お絹" }, { 2.0, "志乃" } }, hiY = -13.75, hiZ = 2.82,
}
for i, q in D.hi do D.pt["hi" .. i] = { q[1], D.hiY - 0.9 }; if q[2] == "" then D.shiro = i end end
local seed = 71
local function rnd(a: number, b: number): number seed = (seed * 16807) % 2147483647; return a + (b - a) * (seed / 2147483647) end
local function put(...) table.insert(D.list, { ... }) end
put("SatoG", 0, -28, -0.03, 0, 0, 1)
put("Mon", 0, -13, 0, 0, 0, 1)
put("Hokora", 0, 3.8, 0, 0, 0, 1.25)
put("Torii", 0, -5.4, 0, 0, 0.6, 1.05)
for i = -1, 1, 2 do put("Toro", i * 2.2, -3.4, -0.03, 90 - i * 50, i, 0.95) end
put("Toro", -2.5, -61, -0.03, 60, 2, 0.95)
put("Kagari", 1.9, -48.4, 0, 30, 0, 1)
put("Jizo", -2.5, -8, -0.02, 30, 0, 1)
put("Jizo", -2.9, -7.4, -0.02, 34, 0, 0.85)
for i, q in D.hi do put("Lamp", q[1], D.hiY, D.hiZ, rnd(-8, 8), rnd(-1.5, 1.5), 0.9) end
local y = -76
while y < 1.2 do -- 敷石。広場の中は、まばらに
	if not (y > -43 and y < -29) then
		local w = math.sin(y * 0.21) * 0.35 * math.clamp((-20 - y) / 20, 0, 1)
		put("Slab" .. math.floor(rnd(0, 2.99)), w + rnd(-0.55, -0.35), y, -0.05, rnd(-8, 8), rnd(-1.5, 1.5), 1)
		put("Slab" .. math.floor(rnd(0, 2.99)), w + rnd(0.3, 0.5), y + rnd(-0.1, 0.1), -0.05, rnd(-8, 8), rnd(-1.5, 1.5), 1)
	end
	y += 0.82
end
for _, q in { { -3.5, -66, 0.8 }, { 3.3, -56.5, 1.1 }, { -8.9, -33, 1.2 }, { 8.6, -40.5, 1 }, { -6.2, -44.6, 0.7 }, { 4.2, -18, 0.9 } } do put("RockB", q[1], q[2], -0.05, rnd(0, 360), 0, q[3]) end
-- 竹：道ぎわは密に、奥は粗く
local x = -25
while x <= 25 do
	local v = -84
	while v <= 16 do
		local a, b = x + rnd(-0.8, 0.8), v + rnd(-0.8, 0.8)
		local d = Rules.edge(D, a, b)
		local wall = math.abs(b + 13) < 2.4 and math.abs(a) < 12
		local yashiro = math.abs(a) < 3 and b > 1 and b < 7
		if d > 0.7 and d < 15 and not wall and not yashiro and rnd(0, 1) < (d < 4 and 0.95 or d < 8 and 0.55 or 0.28) then put("Bamboo" .. math.floor(rnd(0, 2.99)), a, b, -0.05, rnd(0, 360), rnd(-2, 2), rnd(0.85, 1.15)) end
		v += 2.1
	end
	x += 2.1
end
return D
