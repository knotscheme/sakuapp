--!strict
-- 地図の決まりごと：ゲームの場所を紙の上へ移す、歩いた所を覚える。絵と升目は ChartData（tools/wiki_map.py）
local Data = require(script.Parent:WaitForChild("ChartData")) :: any
local Chart = { list = Data.list, wide = Data.wide, cell = Data.cell, tile = Data.tile, see = 9.5 } -- see: 歩くと晴れる広さ（m）
-- ゲームの x, y（m）→ 紙の左上からの m と、どの枠の内か
function Chart.lay(n: number, x: number, y: number): (number, number, number)
	local c = Data.list[n]
	local k = #c.sect
	for i, q in c.sect do if x >= q[1] and x <= q[2] and y >= q[3] and y <= q[4] then k = i; break end end
	return x + c.sect[k][5] - c.x0, c.y1 - y - c.sect[k][6], k
end
-- 記録は、升を左上から 4 つずつ 1 文字（16 進）にした物
function Chart.has(s: string, i: number): boolean
	local v = tonumber(string.sub(s, i // 4 + 1, i // 4 + 1), 16)
	return v ~= nil and bit32.btest(v, bit32.lshift(1, i % 4))
end
function Chart.join(a: string, b: string): string
	if a == "" or a == b then return b elseif b == "" then return a end
	local t = table.create(math.max(#a, #b))
	for i = 1, math.max(#a, #b) do t[i] = string.format("%x", bit32.bor(tonumber(string.sub(a, i, i), 16) or 0, tonumber(string.sub(b, i, i), 16) or 0)) end
	return table.concat(t)
end
-- 今いる所のまわりを晴らす。同じ枠（部屋）の内だけ。変わらなければ、同じ文字を返す
function Chart.mark(n: number, s: string, x: number, y: number): string
	local c = Data.list[n]
	if not c then return s end
	local u, v, k = Chart.lay(n, x, y)
	local e, r = Chart.cell, Chart.see
	local add: { [number]: number } = {}
	for j = math.max(0, (v - r) // e), math.min(c.rows - 1, (v + r) // e) do
		for i = math.max(0, (u - r) // e), math.min(c.cols - 1, (u + r) // e) do
			if ((i + 0.5) * e - u) ^ 2 + ((j + 0.5) * e - v) ^ 2 > r * r or tonumber(string.sub(c.mask[j + 1], i + 1, i + 1)) ~= k then continue end
			local q = j * c.cols + i
			if not Chart.has(s, q) then add[q // 4 + 1] = bit32.bor(add[q // 4 + 1] or 0, bit32.lshift(1, q % 4)) end
		end
	end
	if next(add) == nil then return s end
	local t = string.split(s .. string.rep("0", math.ceil(c.rows * c.cols / 4) - #s), "")
	for i, b in add do t[i] = string.format("%x", bit32.bor(tonumber(t[i], 16) or 0, b)) end
	return table.concat(t)
end
return Chart
