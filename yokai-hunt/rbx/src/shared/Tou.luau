--!strict
-- 百灯の塔の決まり：階ごとの相手と強さ、褒美、灯の階、放置の設定、番付の点、伝説の刀。数字と言葉はここに集める
local C = require(script.Parent:WaitForChild("Config")) :: any
local T: any = { n = 40, id = "tou", top = 50, every = 10, cap = 600 } -- top: いま登れる階。cap: 二度目からの銭の、一日の上限
T.on = C.tou == true
-- 十階ごとの組。foes: 雑魚（弱い順）、mid: 五階目の大物、boss: 十階目の主
T.band = {
	{ foes = { "katashiro", "gaki", "karakasa" }, mid = nil, boss = "kamaitachi" },
	{ foes = { "mokugyo", "karasu" }, mid = "datara", boss = "tengu" },
	{ foes = { "dorotabo", "kappa" }, mid = "gama", boss = "ushioni" },
	{ foes = { "momen", "ningyo" }, mid = "tsuchigumo", boss = "jorogumo" },
	{ foes = { "chochin", "shamisen" }, mid = "oboro", boss = "honeonna" },
} :: { any }
function T.of(f: number): (any, number) return T.band[math.min((f - 1) // 10 + 1, #T.band)], (f - 1) % 10 + 1 end -- その階の組と、組の中で何階目か
function T.nushi(f: number): boolean return f % T.every == 0 end
function T.big(f: number): boolean local b, k = T.of(f); return k == 10 or k == 5 and b.mid ~= nil end -- 広い「主の階」で戦うか
-- その階に出る相手。一組ずつ順に出る
function T.waves(f: number): { { string } }
	local b, k = T.of(f)
	if k == 10 then return { { b.boss } } elseif k == 5 and b.mid then return { { b.mid } } end
	local l = b.foes
	local a, z = l[1], l[#l]
	local m = l[math.min(2, #l)]
	if k == 1 then return { { a, a }, { a, a } }
	elseif k == 2 then return { { a, a, a }, { m } }
	elseif k == 3 then return { { m, a }, { m, a } }
	elseif k == 4 then return { { a, a, a }, { m, m } }
	elseif k == 5 then return { { z }, { z, z } }
	elseif k == 6 then return { { m, m }, { m, a, a } }
	elseif k == 7 then return { { z, a }, { z, a, a } }
	elseif k == 8 then return { { a, a, a, a }, { z, m } }
	end
	return { { z, m }, { z, m, a } } -- 九階目：主の前
end
-- 強さ（Config.level と同じ形）
function T.level(f: number): any
	local u = f - 1
	return { name = f .. "階", line = "", hp = 0.85 + 0.013 * u, dmg = 0.8 + 0.013 * u, pace = math.max(0.6, 1 - 0.006 * u), speed = 1 + 0.0015 * u, crowd = f > 30 and 1 or 0, more = 0, gift = 1 }
end
---------------------------------------------------------------- 登り始められる階
function T.start(f: number): number return (f - 1) // T.every * T.every + 1 end -- その階の「灯の階」
function T.starts(best: number): { number }
	local o = { 1 }
	for f = T.every, math.min(best, T.top - 1), T.every do table.insert(o, f + 1) end
	return o
end
function T.fit(best: number, f: any): number -- 選んだ階が、まだ登れない所なら、いちばん近い下の灯の階へ
	if typeof(f) ~= "number" or f ~= f then return 1 end
	local o = 1
	for _, s in T.starts(best) do if s <= f then o = s end end
	return o
end
---------------------------------------------------------------- 褒美
function T.prize(f: number, drops: any): { [string]: number } -- 初めて越えた時
	local o: { [string]: number } = { zeni = 30 + 4 * f, tama = 1 + f // 10 }
	local l = T.waves(f)
	local w = l[#l]
	local d, ids = drops[w[1]] or {}, {}
	for id in d do if id ~= "tama" and id ~= "zeni" then table.insert(ids, id) end end
	table.sort(ids)
	if #ids > 0 then local id = ids[f % #ids + 1]; o[id] = (o[id] or 0) + (T.nushi(f) and 2 or 1) end
	if T.nushi(f) then o.maga = 3; o.zeni += 100 end
	return o
end
function T.coin(f: number): number return 8 + f // 5 end -- 二度目から
-- 今日もらった分「日:銭」から、渡せる銭と、書き直す字
function T.daily(s: any, day: number, want: number): (number, string)
	local d, v = string.match(tostring(s or ""), "^(%d+):(%d+)$")
	local had = tonumber(d) == day and tonumber(v) or 0
	local n = math.clamp(T.cap - had, 0, want)
	return n, day .. ":" .. had + n
end
---------------------------------------------------------------- 伝説の刀は四本（利用者の指定）。通常の刀を三本とも育て、塔だけの素材を添えて、巫女が新しい一本を打つ。三本は手元に残る
T.shin = {
	kaminari = { name = "神鳴", f = 10, item = "kusuritsubo", from = { "tsujikaze", "hataori", "kumoi" } },
	naraku = { name = "奈落", f = 20, item = "tengubane", from = { "yamaoroshi", "yatsuka", "muen" } },
	namidaame = { name = "涙雨", f = 30, item = "uminoishi", from = { "nureba", "yonaki", "hyoka" } },
	ieji = { name = "家路", f = 40, item = "tsukishiro", from = { "yakusoku", "wadachi", "kaeribi" } },
} :: { [string]: any }
T.shinOrder = { "kaminari", "naraku", "namidaame", "ieji" }
T.items = { -- 絵は、利用者の一枚が届いてから付ける
	kusuritsubo = "三番目の薬壺", tengubane = "大天狗の風切羽", uminoishi = "海の涙石", tsukishiro = "月白の糸巻", hyakutou = "百灯の芯", hidane = "火種の鉢",
} :: { [string]: string }
T.itemOrder = { "hyakutou", "kusuritsubo", "tengubane", "uminoishi", "tsukishiro", "hidane" }
T.need = { lv = 5, own = 3, wick = 30, seed = 1, tama = 60, zeni = 3000 }
T.luck = { own = 0.2, ownMiss = 5, seed = 0.1, seedMiss = 10, wick = 0.25 } -- Miss: これだけ続けて外れたら、次は必ず出る
function T.cost(id: string): { [string]: number }? local q = T.shin[id]; return q and { [q.item] = T.need.own, hyakutou = T.need.wick, hidane = T.need.seed, tama = T.need.tama, zeni = T.need.zeni } or nil end
-- 打てるか。足りない所の名を返す（nil: 打てる）。gear: 持っている刀と、鍛えた段
function T.lack(id: string, gear: any, mat: any): string?
	local q, cost = T.shin[id], T.cost(id)
	if not q or not cost or gear[id] ~= nil then return "none" end -- もう持っている
	for _, k in q.from do if gear[k] == nil then return "sword" end end
	for _, k in q.from do if gear[k] < T.need.lv then return "lv" end end
	for k, v in cost do if (mat[k] or 0) < v then return "mat" end end
	return nil
end
-- 階を越えた時に拾う、伝説の素材。hand: その階を、自分の手だけで越えたか。roll, roll2: 0〜1。miss: 続けて外れた数。maiden: 自分の手では初めて越えた
-- 二つ目の返り値は、次の外れの数（nil: くじを引いていない）
function T.drop(f: number, hand: boolean, roll: number, roll2: number, miss: number, maiden: boolean): ({ [string]: number }, number?)
	local o: { [string]: number } = {}
	if f > 20 and roll2 < T.luck.wick then o.hyakutou = 1 end -- 共通の品だけは、自動でも出る
	if not hand then return o, nil end
	local item, hit = nil, false
	for _, q in T.shin do if q.f == f then item, hit = q.item, roll < T.luck.own or miss >= T.luck.ownMiss end end
	if f == 50 then item, hit = "hidane", maiden or roll < T.luck.seed or miss >= T.luck.seedMiss end
	if not item then return o, nil end
	if hit then o[item] = 1 end
	return o, hit and 0 or miss + 1
end
---------------------------------------------------------------- 放置の設定
-- won: 1 登りつづける 2 同じ階をくり返す 3 止まる　lost: 1 同じ階から 2 灯の階から 3 一階から 4 里へ帰る
T.won, T.lost = { "登りつづける", "同じ階をくり返す", "止まる" }, { "同じ階から", "灯の階から", "一階から", "里へ帰る" }
T.std = { auto = 0, won = 1, lost = 1, boss = 0, ougi = 1, drink = 1, from = 1 }
T.keys = { "auto", "won", "lost", "boss", "ougi", "drink", "from" }
T.most = { auto = 1, won = 3, lost = 4, boss = 1, ougi = 1, drink = 1, from = 1000 }
T.least = { auto = 0, won = 1, lost = 1, boss = 0, ougi = 0, drink = 0, from = 1 }
function T.read(s: any): any -- 「0,1,1,0,1,1,1」→ 設定。おかしな所は、はじめの値
	local l, o = string.split(typeof(s) == "string" and #s < 40 and s or "", ","), {}
	for i, k in T.keys do
		local v = tonumber(l[i])
		o[k] = v and v % 1 == 0 and v >= T.least[k] and v <= T.most[k] and v or T.std[k]
	end
	return o
end
function T.write(o: any): string local l = {}; for i, k in T.keys do l[i] = tostring(o[k] or T.std[k]) end; return table.concat(l, ",") end
-- 次に行く階。0: その場で止まる　-1: 里へ帰る
function T.next(set: any, f: number, won: boolean): number
	if not won then return set.lost == 1 and f or set.lost == 2 and T.start(f) or set.lost == 3 and 1 or -1 end
	if set.won == 2 then return f elseif set.won == 3 or f >= T.top or set.boss == 1 and T.nushi(f + 1) then return 0 end
	return f + 1
end
---------------------------------------------------------------- 番付：自分の手で登った高さ。同じ階なら、その階を越えた速さ
function T.score(f: number, sec: number): number return f * 10000 + math.clamp(9999 - math.floor(sec * 10 + 0.5), 0, 9999) end
function T.unscore(v: number): (number, number) return v // 10000, (9999 - v % 10000) / 10 end
function T.say(v: number): string local f, s = T.unscore(v); return f .. "階　" .. string.format("%.1f", s) .. "秒" end
---------------------------------------------------------------- 塔の中では、主の戦う場所を「主の階」へ移す。サーバーと画面の両方で呼ぶ
T.R = 10.6 -- 戦う円の大きさ（m）
function T.cy(f: number): number return T.big(f) and 120 or 0 end
function T.move()
	for _, b in T.band do
		for _, k in { b.mid, b.boss } do local m = C.mobs[k]; if m then m.area = { 0, 120, T.R } end end
	end
	for _, k in { "datara", "kage" } do if C.mobs[k] then C.mobs[k].area = { 0, 120, T.R } end end
end
function T.may(cleared: any, admin: any, first: string): boolean return T.on and (admin == true or table.find(string.split(tostring(cleared or ""), ","), first) ~= nil) end
return T
