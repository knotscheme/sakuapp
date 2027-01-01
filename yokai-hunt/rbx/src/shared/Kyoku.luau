--!strict
-- 陽子編三章「弾く人のいない曲」：床の譜面・拍子を刻む箱・すり減った鍵・子守唄。サーバーと画面が、同じ決まりを使う
local K = {}
-- 渡り廊下：床板は五列。五段ずつ、二組。譜面の丸と同じ列だけが、正しい板
K.LANE, K.HALF, K.N = 0.80, 0.75, 5
K.RET = { 203.4, 205.7, 208.0, 210.3, 212.6, 218.6, 220.9, 223.2, 225.5, 227.8 } -- 段の真ん中（奥行き m）。Stage24 の pt.ret と同じ
K.SPAN = { 202.4, 214.2, 217.6, 229.4 } -- 一組目の始まりと終わり、二組目の始まりと終わり
function K.lane(x: number): number return math.clamp(math.floor(x / K.LANE + 0.5) + 3, 1, 5) end
function K.x(lane: number): number return (lane - 3) * K.LANE end
-- 譜面を書く。a: 0〜1 の数を返す物。隣の段とは二列までしか離れず、同じ列は続かない
function K.kaku(a: () -> number): string
	local s = ""
	for g = 1, 2 do
		local was = math.floor(a() * 5) + 1
		s ..= tostring(was)
		for _ = 2, K.N do
			local can = {}
			for i = 1, 5 do if i ~= was and math.abs(i - was) <= 2 then table.insert(can, i) end end
			was = can[math.floor(a() * #can) + 1]
			s ..= tostring(was)
		end
		if g == 1 then s ..= "," end
	end
	return s
end
function K.maru(fu: string, row: number): number -- その段の、丸の列
	return tonumber(string.sub(fu, row > K.N and row + 1 or row, row > K.N and row + 1 or row)) or 3
end
-- いま踏んでいる段。板のふちの 0.1 m は、数えない
function K.dan(y: number): number
	for i, q in K.RET do if math.abs(y - q) < K.HALF - 0.1 then return i end end
	return 0
end
-- その一歩は正しいか。0: 板の上ではない、1: 合っている、-1: ちがう板
function K.fumu(fu: string, x: number, y: number): (number, number)
	local d = K.dan(y)
	if d == 0 then return 0, 0 end
	local m = K.maru(fu, d)
	return math.abs(x - K.x(m)) < K.LANE / 2 + 0.12 and 1 or -1, d -- 隣へ少しはみ出すのは、許す
end
-- 控えの間：盤は一定に回る。箱は三つ。盤が一回りする間に、ちょうど一往復する箱が、一つだけある
K.BAN = 2.4
local ZURE = { 1.35, 3.9 }
function K.haku(i: number, ok: number): number -- 箱 i の、一往復の秒
	if i == ok then return K.BAN end
	local k = 0
	for j = 1, i do if j ~= ok then k += 1 end end
	return ZURE[k]
end
function K.furi(i: number, ok: number, t: number): number -- 振り子の傾き（-1〜1）
	return math.sin(t / K.haku(i, ok) * 2 * math.pi)
end
function K.nokori(tome: string, ok: number): number -- 0: まだ、1: 一つだけ正しく残った、-1: 残した箱がちがう
	local n, left = 0, 0
	for i = 1, 3 do if string.sub(tome, i, i) ~= "1" then n += 1; left = i end end
	if n ~= 1 then return n == 0 and -1 or 0 end
	return left == ok and 1 or -1
end
-- すり減った鍵：左から五つ。へこみの深い順に弾くと、子守唄になる
K.JUN = { 3, 5, 4, 2, 1 } -- 弾く順（鍵の番号）
K.TAKASA = { 1, 1.1225, 1.2599, 1.4983, 1.6818 } -- 音の高さ（ドレミソラ）
K.fukasa = {} :: { number } -- 鍵ごとの、へこみの深さ（1 がいちばん深い）
for i, k in K.JUN do K.fukasa[k] = 1 - (i - 1) * 0.19 end
-- 校歌（譜面の通り。ちがう鍵）
K.KOKA = { 1, 2, 3, 3, 2 }
-- 親玉との戦い：床の五つの鍵を、覚えた順に踏む。三つ、四つ、五つと長くなる
K.NAGASA = { 3, 4, 5 }
K.NERU = { 6.5, 7.0, 7.5 } -- 唄の間、足が止まる秒
K.R = 0.95 -- 鍵を踏んだと数える、真ん中からの近さ（m）
function K.nagasa(kai: number): number return K.NAGASA[math.min(kai + 1, #K.NAGASA)] end
function K.neru(kai: number): number return K.NERU[math.min(kai + 1, #K.NERU)] end
-- 一つ踏んだ。now: いままでに踏んだ数。返り値：新しい数（ちがう鍵なら、始めから。ただし一つ目の鍵なら 1）
function K.susumu(now: number, kagi: number): (number, boolean)
	if K.JUN[now + 1] == kagi then return now + 1, true end
	return kagi == K.JUN[1] and 1 or 0, false
end
K.TOGIRE = 2 -- 曲が途切れた時、ここまでは踏んだ事になる（三つ目から、続きを踏む）
K.TOMARU = 0.5 -- ちがう鍵は、これだけとどまった時だけ、踏んだ事にする
-- 子守唄。{ 鍵の番号, 長さ（拍）}。自作。「よんで」と名を呼ぶ所だけ、音が無い（0）
K.UTA = { { 3, 1 }, { 5, 1 }, { 4, 2 }, { 2, 1 }, { 1, 2 }, { 0, 1 }, { 3, 1 }, { 5, 1 }, { 4, 1 }, { 3, 1 }, { 2, 3 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 3, 2 }, { 2, 1 }, { 1, 3 }, { 0, 2 } }
return K
