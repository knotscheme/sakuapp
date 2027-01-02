--!strict
-- 八章の湯治宿：倒れる灯・三人の独り言・二人の綴・鵺の名。サーバーと画面が、同じ決まりを使う
local Yu = {}
-- 同じ廊下：辻から見た出口（m）。L 左・F 奥・R 右。湯気は湯のある方から来て、灯を反対へ倒す。湯気の来る方が、正しい道
Yu.exits = { L = { -8.4, 0 }, F = { 0, 8.4 }, R = { 8.4, 0 } } :: { [string]: { number } }
Yu.WAYS, Yu.TURNS = { "L", "F", "R" }, 3 -- 曲がる回数
function Yu.lean(way: string): (number, number) local e = Yu.exits[way]; return -e[1] / 8.4, -e[2] / 8.4 end -- 灯の倒れる向き
function Yu.next(way: string, roll: number): string -- 同じ向きは続けない。roll: 0〜1
	local l = {}
	for _, k in Yu.WAYS do if k ~= way then table.insert(l, k) end end
	return l[math.min(#l, math.floor(roll * #l) + 1)]
end
function Yu.exit(tsuji: { number }, x: number, y: number): string? -- どの出口に立っているか
	for _, k in Yu.WAYS do
		local e = Yu.exits[k]
		if (x - tsuji[1] - e[1]) ^ 2 + (y - tsuji[2] - e[2]) ^ 2 < 2.6 ^ 2 then return k end
	end
	return nil
end
-- 三つの客間。九つの独り言は、混ざって聞こえる。of: 1 松・2 竹・3 梅
Yu.rooms = { { id = "matsu", name = "松の間" }, { id = "take", name = "竹の間" }, { id = "ume", name = "梅の間" } }
Yu.words = {
	{ of = 2, t = "湯は、膝までで、いい" },
	{ of = 1, t = "この鋏、右の手だと、噛むの" },
	{ of = 3, t = "のれんって、くぐらなくても、とおれるよ" },
	{ of = 1, t = "字を書いても、袖が汚れないの。みんなは、汚すのに" },
	{ of = 3, t = "とだなの飴、だれか、とって" },
	{ of = 2, t = "橋を架けたのは、舟に乗りたくねえからだ" },
	{ of = 3, t = "おゆが、あごまで、きちゃう" }, -- 水が怖いのではなく、背が低い
	{ of = 2, t = "雨の晩は、桶に落ちる音でも、目が覚める" },
	{ of = 1, t = "ならんで食べる時は、わたしが左。ひじが、当たるから" },
}
function Yu.sorted(s: string): number -- "213…" の九文字。合っている数。形がおかしければ -1
	if #s ~= #Yu.words or string.match(s, "^[123]+$") == nil then return -1 end
	local n = 0
	for i, w in Yu.words do if string.sub(s, i, i) == tostring(w.of) then n += 1 end end
	return n
end
-- 二人の綴：まだ誰にも話していない事（布の下で見た光景）を言う方が、偽物
Yu.twin = {
	{ q = "宿帳のことを聞く", real = "白紙が三人分。消えたのではなく、書かれなかったのだと思います", fake = "白紙が三人分。消えたのではなく、書かれなかったのだと思います", vr = "tw1", vf = "tw1" },
	{ q = "三人のことを聞く", real = "独り言しか、聞けていません。顔は、まだ", fake = "独り言しか、聞けていません。……あなたが、名を呼ぶのでしょう", vr = "tw2r", vf = "tw2f" },
	{ q = "わたしの目のことを聞く", real = "……その話は、まだ、しないでください", fake = "布の下では、村の人たちが、笑って手を振っていました。あの日のまま", vr = "tw3r", vf = "tw3f" },
}
-- 鵺の三つの動きと、呼ぶ名
Yu.souls = { mio = { name = "澪", sign = "左の腕だけで薙ぐ", kuse = "左の手で薙ぐ" }, genji = { name = "源次", sign = "湯に触れず、跳ぶ", kuse = "畳から畳へ跳ぶ" }, otama = { name = "おたま", sign = "腰より低い所を払う", kuse = "足もとを払う" } } :: { [string]: any }
Yu.order = { "mio", "genji", "otama" }
Yu.GRACE = { solo = 2.4, many = 1.3 } -- 動きが終わってから、名を呼べる間（秒）
Yu.THUNDER = 1.25 -- 湯が光ってから、雷が落ちるまで
function Yu.dry(isles: { { number } }, x: number, y: number): boolean -- 畳の上か。isles: 真ん中 x・y、幅、奥行き
	for _, q in isles do if math.abs(x - q[1]) <= q[3] / 2 + 0.25 and math.abs(y - q[2]) <= q[4] / 2 + 0.25 then return true end end
	return false
end
return Yu
