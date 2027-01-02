--!strict
-- 合言葉（コード）。言葉そのものはここに書かず、混ぜた値だけを置く。増やす時：tools/rbx_code.py <コード> で値を出す
local Codes = {}
Codes.of = {
	["fac6faab14c5fdf870de028357e84876d4333865b89db4129fceb1241160c87a"] = { id = "outfits", say = "着せ替えを、すべて着られるようになった" },
	["a6ab75139bdd1b10121c800e1d574b557a0151665c66a4d4d9e98fd42c4c09a8"] = { id = "dev", say = "開発者の姿を、着られるようになった" },
} :: { [string]: any }
local K = {}
do -- 素数の立方根の小数部
	local n, c = 2, 0
	while c < 64 do
		local prime = true
		for i = 2, math.floor(math.sqrt(n)) do if n % i == 0 then prime = false; break end end
		if prime then c += 1; local r = n ^ (1 / 3); K[c] = math.floor((r % 1) * 4294967296) end
		n += 1
	end
end
local H0 = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
function Codes.sha(s: string): string
	local h = table.clone(H0)
	local m = s .. "\128" .. string.rep("\0", (55 - #s) % 64) .. string.pack(">I8", #s * 8)
	for p = 1, #m, 64 do
		local w = { string.unpack(">" .. string.rep("I4", 16), m, p) } :: { number }
		for i = 17, 64 do
			local a, b = w[i - 15], w[i - 2]
			w[i] = bit32.band(w[i - 16] + bit32.bxor(bit32.rrotate(a, 7), bit32.rrotate(a, 18), bit32.rshift(a, 3)) + w[i - 7] + bit32.bxor(bit32.rrotate(b, 17), bit32.rrotate(b, 19), bit32.rshift(b, 10)), 0xffffffff)
		end
		local a, b, c, d, e, f, g, q = table.unpack(h)
		for i = 1, 64 do
			local t1 = q + bit32.bxor(bit32.rrotate(e, 6), bit32.rrotate(e, 11), bit32.rrotate(e, 25)) + bit32.bxor(bit32.band(e, f), bit32.band(bit32.bnot(e), g)) + K[i] + w[i]
			local t2 = bit32.bxor(bit32.rrotate(a, 2), bit32.rrotate(a, 13), bit32.rrotate(a, 22)) + bit32.bxor(bit32.band(a, b), bit32.band(a, c), bit32.band(b, c))
			q, g, f, e, d, c, b, a = g, f, e, bit32.band(d + t1, 0xffffffff), c, b, a, bit32.band(t1 + t2, 0xffffffff)
		end
		for i, v in { a, b, c, d, e, f, g, q } do h[i] = bit32.band(h[i] + v, 0xffffffff) end
	end
	return string.pack(">I4I4I4I4I4I4I4I4", table.unpack(h))
end
-- 打ち間違えにくいように、大文字と小文字、ハイフンや空白の違いは見ない
function Codes.find(s: string): any
	local k = string.gsub(string.upper(s), "[^%w]", "")
	if #k < 8 or #k > 24 then return nil end
	local d = "magagari" .. k
	for _ = 1, 300 do d = Codes.sha(d) end
	return Codes.of[(string.gsub(d, ".", function(c) return string.format("%02x", string.byte(c)) end))]
end
return Codes
