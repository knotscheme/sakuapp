--!strict
-- 刀を使う理由：①効く刀（妖怪ごとに、よく通る刀）②馴染みと宿す（使い込んだ刀の力を、ほかの刀へ二つまで移す）③今日の刀（日替わりの三本は、素材が二倍）
local N = {}
N.dmg = 1.5 -- 効く刀の、傷の倍率。ほかの刀は、弱くしない
-- 大物ごとの、効く刀。前の章の主の刀は必ず入れ、買う刀だけで決めない。why は、狩りへ出る画面に出す
N.works = {
	oni = { "honeshigure", "tsujikaze", "uemura", "hatsuhi" }, tengu = { "yakusoku", "tsujikaze", "shiranagashi", "guren" },
	ushioni = { "yamaoroshi", "nureba", "honeshigure", "kyubi" }, jorogumo = { "yonaki", "mizukagami", "guren", "mukaebi" },
	honeonna = { "hataori", "yatsuka", "shiranagashi", "kyubi" }, gashadokuro = { "hyoka", "wadachi", "yakusoku", "yatsuka" },
	umibozu = { "muen", "shirasawari", "mizukagami", "hatsuhi" }, nue = { "kaeribi", "yamaoroshi", "hataori", "yuibi" },
	tenko = { "kumoi", "shirasawari", "nureba", "yuibi" }, yopiano = { "jusanya", "yatsuka", "kumoi", "guren" }, dankazoe = { "yugane", "tsujikaze", "hyoka", "mukaebi" }, shishi = { "wadachi", "muen", "uemura", "yugane" },
} :: { [string]: { string } }
if script and (require(script.Parent.Config) :: any).yo2 then N.works.shishi[3] = "jusanya" end -- 次の章ができたら、その主へも
if script and (require(script.Parent.Config) :: any).yo3 then N.works.nue[4] = "meigen" end
function N.fits(blade: string, kind: string?): boolean local l = kind and N.works[kind]; return l ~= nil and table.find(l, blade) ~= nil end

-- 馴染み：小さい妖怪で一、大物で十。満ちると、その刀の力を、ほかの刀へ宿せる
N.full, N.small, N.big, N.slots = 50, 1, 10, 2
-- 宿す力。技の絵や動きは移らず、力だけが小さく移る
N.soul = {
	mumei = { say = "攻めが、三分上がる", mul = { atk = 1.03 } },
	shiranagashi = { say = "避けた直後の一太刀が、二割重くなる", dodge = 1.2 },
	uemura = { say = "妖怪を祓うと、体力が少し戻る", eat = { 4, 20 } },
	honeshigure = { say = "崩す力が、八分上がる", mul = { post = 1.08 } },
	tsujikaze = { say = "太刀が、三分速くなる", mul = { speed = 1.03 } },
	yakusoku = { say = "溜め斬りの傷が、一割増える", mul = { deep = 1.1 } },
	nureba = { say = "同じ相手を斬り続けると、傷が一割まで深くなる", pile = { 0.02, 5 } },
	yamaoroshi = { say = "見切った時の気が、二割五分増える", mul = { parry = 1.25 } },
	mizukagami = { say = "避けた時の気が、四割増える", mul = { dodge = 1.4 } },
	yonaki = { say = "体力が三割を切ると、攻めが一割上がる", mul = { edge = 1.1 } },
	hataori = { say = "体勢を崩した敵への傷が、八分増える", mul = { split = 1.08 } },
	hyoka = { say = "見切ったあとの五秒、攻めが八分上がる", mul = { bloom = 1.08 } },
	yatsuka = { say = "受ける傷が、五分減る", mul = { guard = 0.95 } },
	wadachi = { say = "足が、四分速くなる", mul = { foot = 1.04 } },
	shirasawari = { say = "見切れる間が、わずかに延びる", add = { wide = 0.02 } },
	muen = { say = "体力の上限が、十二増える", add = { hp = 12 } },
	kaeribi = { say = "水で戻る体力が、一割五分増える", mul = { heal = 1.15 } },
	kumoi = { say = "斬ってたまる気が、八分増える", mul = { gain = 1.08 } },
	yugane = { say = "奥義のあと、気が八分のこる", add = { keep = 0.08 } },
	jusanya = { say = "十三太刀目だけ、傷が七割増える", jusan = 1.7 },
	kaminari = { say = "太刀が二分速く、会心が二分出やすくなる", mul = { speed = 1.02 }, add = { crit = 0.02 } },
	naraku = { say = "崩す力が六分上がり、受ける傷が三分減る", mul = { post = 1.06, guard = 0.97 } },
	namidaame = { say = "斬ってたまる気が五分増え、体力がわずかに戻る", mul = { gain = 1.05 }, add = { regen = 0.3 } },
	ieji = { say = "攻めが二分上がり、体力の上限が八増える", mul = { atk = 1.02 }, add = { hp = 8 } },
	meigen = { say = "攻めが二分、崩す力が四分上がる", mul = { atk = 1.02, post = 1.04 } },
	yuibi = { say = "戦いの間、体力がわずかに戻る", add = { regen = 0.4 } },
	kyubi = { say = "無双が、一秒半伸びる", add = { musou = 1.5 } },
	guren = { say = "会心が、四分出やすくなる", add = { crit = 0.04 } },
	mukaebi = { say = "奥義の気が、一割たまった所から始まる", add = { start = 10 } },
	hatsuhi = { say = "駆ける息が、一割五分長く続く", mul = { breath = 1.15 } },
} :: { [string]: any }
function N.read(s: any): { string } -- 「a,b」→ 宿している刀の名。知らない名・同じ名は落とす
	local t = {}
	for _, k in string.split(typeof(s) == "string" and s or "", ",") do if N.soul[k] and not table.find(t, k) and #t < N.slots then table.insert(t, k) end end
	return t
end
function N.apply(s: any, list: any): any -- 刀の力（Forge.stats）へ、宿した力を足す
	for _, k in N.read(list) do
		local q = N.soul[k]
		for i, v in q.mul or {} do s[i] *= v end
		for i, v in q.add or {} do s[i] += v end
		s.after = math.max(s.after or 1, q.dodge or 1); s.eat = q.eat or s.eat; s.pile = q.pile or s.pile; s.jusan = q.jusan or s.jusan
	end
	return s
end

-- 今日の刀：持っている刀から三本。日と人で決まり、作り直しても同じ
N.today, N.gift = 3, 2
function N.pick(day: number, user: number, have: { string }): { string }
	local t = {}
	for _, k in have do
		if not N.soul[k] then continue end
		local h = (day * 7919 + user % 100003) % 1000003
		for i = 1, #k do h = (h * h + string.byte(k, i) * 131 + 17) % 1000003 end
		table.insert(t, { k = k, h = h })
	end
	table.sort(t, function(a, b) return a.h < b.h or a.h == b.h and a.k < b.k end)
	local o = {}
	for i = 1, math.min(N.today, #t) do o[i] = t[i].k end
	return o
end
return N
