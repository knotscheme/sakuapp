--!strict
-- 陽子編二章「十三段目」：ほこりの無い一段・裏返らない鏡・空いた釘・段数えの数え。サーバーと画面が、同じ決まりを使う
local D = {}
-- 階段：いちばん下の段の手前（m）・奥行き・高さ・段の数。当番の板には、十二段と書いてある
D.y0, D.step, D.rise, D.n = -206.2, 0.40, 0.17, 13
D.top = D.y0 + D.step * D.n
-- ほこりも足あとも無い段（下から 1〜13）。階を上るたびに変わる。三回
D.atari = { 9, 5, 11 }
D.kai = #D.atari
function D.at(y: number): number -- その奥行きは、下から何段目か。0: 段の手前、14: 上の床
	return math.clamp(math.floor((y - D.y0) / D.step) + 1, 0, D.n + 1)
end
-- その一歩で、当たりの段を踏んだか。was: 前の所
function D.fumu(kai: number, was: number, y: number): boolean
	local a = D.atari[kai + 1]
	if not a then return false end
	local lo, hi = D.y0 + D.step * (a - 1) + 0.06, D.y0 + D.step * a - 0.06
	return y > lo and y < hi or was <= lo and y >= hi
end
function D.mid(i: number): number return D.y0 + D.step * (i - 0.5) end -- 段の真ん中
-- 鏡：三枚のうち一枚は、鏡ではなく窓。a: 0〜1
function D.kaga(a: number): number return math.min(3, math.floor(a * 3) + 1) end
D.OKURE = 0.6 -- 偽の鏡の中の自分は、これだけ遅れて動く（秒）
-- 段数えの数え：動き kazoe の中で、頭から尾へ一段ずつ跳ねる（tools/yo2_rig.py）
D.FROM, D.EACH = 0.33, 0.24
D.OVER = D.FROM + D.EACH * 13
-- いま光っている段。0: まだ、または数え終えた
function D.lit(e: number): number
	if e < D.FROM or e >= D.OVER then return 0 end
	return math.floor((e - D.FROM) / D.EACH) + 1
end
-- 口で言う数。嘘をつくのは半分より弱ってから。光った段の数だけが本当
D.uso = { { 5, 9 }, { 4, 8 }, { 6, 11 }, { 3, 7 } } -- { この次から, この数へ飛ぶ }
function D.koe(n: number, usotsuki: boolean, id: number): number
	if not usotsuki then return n end
	local q = D.uso[id % #D.uso + 1]
	return n <= q[1] and n or math.min(13, q[2] + n - q[1] - 1)
end
D.kazu = { "一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二", "十三" }
-- 段の板の大きさと、休みの姿勢での傾き（ラジアン・x まわり）。光を重ねるため
D.ita = { { 0.96, 1.452 }, { 0.98, 1.429 }, { 1.01, 1.332 }, { 1.04, 1.096 }, { 1.09, 0.702 }, { 1.14, 0.295 }, { 1.16, 0.077 }, { 1.16, 0.009 }, { 1.14, 0.005 }, { 1.09, 0.014 }, { 1.03, 0.026 }, { 0.94, 0.038 }, { 0.83, 0.044 } } -- { 幅 m, 傾き }
D.ITA = { 0.17, 0.42 } -- 骨から板の上面まで・板の奥行き（m）
return D
