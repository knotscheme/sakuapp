--!strict
-- 一騎打ちの決まりと、試合場（里の中。鍛冶場と蒸し物の屋台の間を抜けた、家の裏）。置く物は里の部品だけ。lay() を呼んだ所で、里の地図に足される
local C = require(script.Parent:WaitForChild("Config")) :: any
local X, Y = -22.5, 0.5
local S: any = {
	at = { X, Y },
	ring = 6.0, -- 戦う二人が動ける半径（m）
	out = 7.8, -- 見る人が歩ける半径。戦いの間は、輪の中へは入れない
	stand = 2.6, -- 始めに向き合う時の、真ん中からの距離
	near = 12, -- 申し込める距離（真ん中から）
	need = 2, round = 5, -- 何本先に取るか、引き分けを入れて何度まで
	sec = 60, ready = 3.4, rest = 3.4, over = 4.4,
	hp = 100,
	day = 3, -- 同じ相手とは、一日に何回まで数えるか
	zeni = { 30, 10 }, -- 勝った人、負けた人
	touch = 0.48, pc = 0.38, late = 0.7, grace = 0.10, -- 見切り。押してから何秒まで効くか・受けになるか・触れた後に間に合う秒
	again = 1.2, thin = 0.18, -- 続けて押した見切りは、この秒数しか効かない
	dodge = 0.42, slip = 0.26, -- 避け。続けて避けると短くなる
	safe = 0.34, -- 打たれた後、次を受けない秒数
	block = 0.3, -- 受けた時に通る割合
	heavy = { 20, 32, 46 }, -- 溜め斬りの一段・二段・三段
}
-- 刀ごとの一太刀。どの刀でも、振り続けた時の強さが同じになるように割り戻す（鍛え・宿した力・守りは入らない）
local BASE = 33 / 1.16 -- 無銘の一巡（三太刀）で 33
local rate: { [string]: number } = {}
local function cycle(blade: string): number
	if rate[blade] then return rate[blade] end
	local n, d, t = C.first[blade], 0, 0
	local id = n
	for _ = 1, 8 do
		local s = C.slash[id]
		d += s.dmg; t += s.cancel / s.speed
		id = s.next
		if id == n or not id then break end
	end
	rate[blade] = BASE / (d / t)
	return rate[blade]
end
-- name: 太刀の名, lv: 溜めの段, hand: 人の持ち味（一撃の重さ）, quick: 刀そのものの速さ
function S.dmg(blade: string, name: string, lv: number, hand: number, quick: number): number
	if name == "heavy" then return math.floor(S.heavy[math.clamp(lv, 1, 3)] * hand + 0.5) end
	local s = C.slash[name]
	if not s then return 0 end
	return math.max(1, math.floor(s.dmg * cycle(blade) / quick * hand + 0.5))
end
-- 刀の技（追い討ち）：締めの太刀が当たると、少し遅れてその刀の技が追う。傷は締めの太刀から分けるので、足した強さは同じ
S.late2 = 0.42 -- 技が届くまで。この間に避ければ、当たらない
local PLAIN: { [string]: boolean } = { mumei = true, shiranagashi = true, uemura = true } -- 狩りでも、追い討ちの技を持たない刀
function S.split(blade: string, name: string, dmg: number): (number, number)
	local s = C.slash[name]
	if not s or not s.last or name == "heavy" or PLAIN[blade] then return dmg, 0 end
	local k = math.floor(dmg * 0.3 + 0.5)
	return dmg - k, k
end
-- 奥義。気は溜まりにくく、次の一本へ持ち越す（だいたい一試合に一度）。どの刀でも傷は同じ
-- give: 与えた・受けた傷から溜まる割, parry: 見切り一度, tame: 構えてから届くまで（この間に避ければ外れる）, reach: 届く間合い(m), sec: 止めの一撃まで, tail: その後の余韻, miss: 外した時の隙
S.ougi = { give = 0.45, parry = 5, tame = 0.65, reach = 5.5, sec = 2.0, tail = 0.5, miss = 1.0, dmg = 30 }
-- いまの刀で出せる太刀か
function S.may(blade: string, name: string): boolean
	local s = C.slash[name]
	return s ~= nil and (name == "heavy" or s.of == blade)
end
S.move = { parry = 0.3, dodge = 0.3, charge = 0.2, draw = 0.5, sheathe = 0.5 } -- 太刀のほかの動き。次までに空ける秒数
-- 試合場の中の点。a: 度（0 が里の方＝東）, d: 真ん中からの距離
local function p(a: number, d: number): (number, number) local r = math.rad(a); return X + math.cos(r) * d, Y + math.sin(r) * d end
S.list, S.solid, S.lights = {}, {}, {}
for _, a in { 48, 138, 222, 312 } do -- 四隅の篝火
	local x, y = p(a, 8.3)
	table.insert(S.list, { "Kagari", x, y, 0, a, 0, 1 }); table.insert(S.solid, { x, y, 0, 0.6, 0.6, 1.3 }); table.insert(S.lights, { x, y, 1.75, 24, 1.9 })
end
for _, a in { 73, 95, 117, 159, 180, 201, 243, 265, 287 } do -- 竹の垣
	local x, y = p(a, 8.5)
	table.insert(S.list, { "Saku", x, y, 0, a + 90, 0, 1 }); table.insert(S.solid, { x, y, a + 90, 3.2, 0.3, 1.3 })
end
for i, a in { 20, 328 } do -- 入り口の幟
	local x, y = p(a, 8.4)
	table.insert(S.list, { i == 1 and "NoboriA" or "NoboriB", x, y, 0, i == 1 and 0 or 180, 0, 1.12 })
end
for i = 0, 2 do table.insert(S.list, { "Street", X, Y, 0.016 + i * 0.004, i * 60 + 15, 0, 1.12 }) end -- 輪の中は、掃いた土
for i = 0, 25 do -- まわりの竹。並びは決まっている
	local a, k = 100 + i * 6.2, i * 7 % 5
	local x, y = p(a + (k - 2) * 1.3, 10.1 + k * 0.75)
	if math.sqrt((x + 17.4) ^ 2 + (y - 13.5) ^ 2) > 5.4 and math.sqrt((x + 19.8) ^ 2 + (y + 11.4) ^ 2) > 5 then table.insert(S.list, { "Bamboo" .. i % 3, x, y, -0.05, i * 77 % 360, (k - 2) * 1.6, 0.92 + k * 0.06 }) end -- 隣の家には、かからないように
end
for i = 0, 33 do -- その奥の竹やぶ。里のはしを隠す
	local k = i * 5 % 7
	local x, y = p(103 + i * 4.6 + (k - 3) * 0.8, 14 + k * 1.05)
	if math.sqrt((x + 17.4) ^ 2 + (y - 13.5) ^ 2) > 5.4 and math.sqrt((x + 19.8) ^ 2 + (y + 11.4) ^ 2) > 5 then table.insert(S.list, { "Bamboo" .. i % 3, x, y, -0.05, i * 53 % 360, (k - 3) * 1.3, 0.95 + k * 0.05 }) end
end
for i, q in { { -7.6, -2.5, 96 }, { -10.4, -2.2, 86 }, { -13.2, -1.9, 82 } } do table.insert(S.list, { "Street", q[1], q[2], 0.004 + i * 0.003, q[3], 0, 0.32 }) end -- 路地の、踏み固めた土
table.insert(S.list, { "Toro", -13.2, -4.4, 0, 20, 0, 0.92 }); table.insert(S.solid, { -13.2, -4.4, 0, 0.6, 0.6, 1.9 }); table.insert(S.lights, { -13.2, -4.3, 1.35, 20, 1.3 })
table.insert(S.lights, { -8.6, -2.2, 2.3, 18, 0.9 }) -- 路地の奥を、ほのかに照らす
S.clear = { { X, Y, S.out } }
S.corr = { { -4, -2.8, -6.5, -2.8, 0.55 }, { -6.9, -2.3, -12.6, -2.1, 1.0 }, { -12.6, -2.1, X, Y, 1.7 } } -- 屋台の脇から路地へ入り、家の裏へ抜ける
S.mouth = { -6.4, -2.7 } -- 路地の入り口
S.gate = { X + 7.2, Y - 1.4 } -- 「一騎打ち」を選ぶ所
local laid = false
-- 里の地図へ足す。竹は、場の中と道の分だけ抜く
function S.lay(V: any)
	if laid or not C.duel then return end
	laid = true
	local function seg(x: number, y: number, c: any): number
		local dx, dy = c[3] - c[1], c[4] - c[2]
		local u = math.clamp(((x - c[1]) * dx + (y - c[2]) * dy) / (dx * dx + dy * dy), 0, 1)
		return math.sqrt((x - c[1] - dx * u) ^ 2 + (y - c[2] - dy * u) ^ 2)
	end
	for i = #V.list, 1, -1 do
		local l = V.list[i]
		local d = math.sqrt((l[2] - X) ^ 2 + (l[3] - Y) ^ 2)
		if string.find(l[1], "^Bamboo") and (d < 9.4 or seg(l[2], l[3], S.corr[2]) < 2.2 or seg(l[2], l[3], S.corr[3]) < 2.6) or l[1] == "Minka" and d < 9 or l[1] == "RockB" and seg(l[2], l[3], S.corr[1]) < 1 then table.remove(V.list, i) -- 場にかかる竹と、奥の空き家と、路地の石
		elseif l[1] == "Minka" and l[4] > 0.1 then V.list[i] = { l[1], l[2], l[3], -0.02, l[5], l[6], l[7] } end
	end
	-- 家の裏の地面は、起伏が 1 m ほどある。平らにならす（真ん中の通りは、もとから平ら）
	local g = V.mesh.SatoGGround
	if g then g[4], g[7] = -0.0114 + 0.012, 0.024 end
	for _, k in { "clear", "corr", "solid" } do for _, q in S[k] do table.insert(V[k], q) end end
end
-- 輪（俵）の一つ一つ：真ん中の x, y, 向き（度）
function S.tawara(): { { number } }
	local t = {}
	for i = 0, 35 do
		local a = i * 10
		if i % 9 ~= 0 or i % 18 ~= 0 then local x, y = p(a, S.ring + 0.12); table.insert(t, { x, y, a }) end
	end
	return t
end
return S
