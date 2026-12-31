--!strict
-- 段位：手合わせで上がる。月ごとに、始めから。一度上がった段は、その月のうちは下がらない
local D = {}
D.at = { 10, 30, 60, 100, 150, 210, 280, 360, 450, 550 } -- 初段〜十段に要る点
D.win, D.lose, D.coin = 10, 4, 20 -- coin: 段が上がるたび、段×この文
local NAME = { "初段", "二段", "三段", "四段", "五段", "六段", "七段", "八段", "九段", "十段" }
function D.month(now: number): string return os.date("!%Y%m", now + 9 * 3600) :: string end -- 日本の月
function D.of(v: number): number local n = 0; for i, a in D.at do if v >= a then n = i end end return n end
function D.name(n: number): string return NAME[n] or "無段" end
-- 控えた字「月:点」→ 今月の点
function D.read(s: any, now: number): number
	local m, v = string.match(tostring(s or ""), "^(%d+):(%d+)$")
	return m == D.month(now) and tonumber(v) or 0
end
-- 手合わせの後の点。mine・his: 始まる前の二人の点
function D.after(mine: number, his: number, won: boolean): number
	local n = D.of(mine)
	if won then return mine + math.clamp(D.win + (D.of(his) - n) * 2, 4, 20) end -- 上の人から取るほど、多く上がる
	return math.max(D.at[n] or 0, mine - D.lose)
end
-- 次の段まで、あと何点。十段なら nil
function D.next(v: number): number? local a = D.at[D.of(v) + 1]; return a and a - v or nil end
return D
