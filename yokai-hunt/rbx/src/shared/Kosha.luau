--!strict
-- 陽子編一章の校舎：無い席・写っていない人・下校の鐘・点呼。サーバーと画面が、同じ決まりを使う
local Kosha = {}
-- 無い席：廊下に出された机を戻す所（m）。床の色が濃い、一番だけが正しい
Kosha.seats = { { -1.70, -118.85 }, { -3.60, -122.10 }, { 1.70, -114.90 } }
Kosha.seat = 1
-- 写っていない人：集合写真の三列。k: 立つ所の数。gap: 影だけが残っている所（後ろの列、左から三人目）
Kosha.rows = { { n = 6, name = "後ろの列" }, { n = 5, name = "中の列" }, { n = 5, name = "前の列" } }
Kosha.gap = { 1, 3 }
function Kosha.photo(): (number, number) local k = 0; for _, q in Kosha.rows do k += q.n end; return k - 1, k end -- 人の数、影の数
function Kosha.utsu(s: string): (number?, number?) -- "1-3" → 列・何人目
	local a, b = string.match(s, "^(%d)%-(%d)$")
	local r, i = tonumber(a), tonumber(b)
	if not r or not i or not Kosha.rows[r] or i < 1 or i > Kosha.rows[r].n then return nil, nil end
	return r, i
end
function Kosha.empty(r: number?, i: number?): boolean return r == Kosha.gap[1] and i == Kosha.gap[2] end
-- 下校の鐘：土曜は四時間目まで
Kosha.bells = 4
Kosha.WAIT = 2.6 -- 最後の一打から、数え終わるまで（秒）
-- 点呼：一字ずつ現れる。who: hito 人の名（返事をする）／ jibun 自分の名（返事をしない）
Kosha.CHAR, Kosha.GRACE = 0.5, 2.2 -- 一字の間・呼び終えてから返事のできる間（秒）
Kosha.names = { "いしだ", "うえの", "おおた", "かわい", "こばやし", "さいとう", "たけうち", "なかの", "はやし", "はやま", "はせべ", "ほりえ", "まつもと", "よしだ" }
Kosha.mine, Kosha.near = "はやせ", "ようこ" -- 終わりに近づくと、母の声に似て、下の名で呼ぶ
Kosha.LOW = 0.45 -- これより体力が減ると、母の声が混ざる
function Kosha.own(name: string): boolean return name == Kosha.mine or name == Kosha.near end
-- 次に呼ぶ名。i: 何度目か（1〜）、a・b: 0〜1。三度に一度ほどは、自分の名。はじめの二度は人の名、三度目は必ず自分の名
function Kosha.call(i: number, low: boolean, last: string, a: number, b: number): string
	if i == 3 or i > 3 and not Kosha.own(last) and a < 0.42 then return low and b < 0.6 and Kosha.near or Kosha.mine end
	local l = {}
	for _, n in Kosha.names do if n ~= last then table.insert(l, n) end end
	return l[math.min(#l, math.floor(b * #l) + 1)]
end
function Kosha.sec(name: string): number return (utf8.len(name) or 3) * Kosha.CHAR + Kosha.GRACE end
return Kosha
