--!strict
-- 刀・守り・素材。数字と言葉はここに集める
local F = {}
local Buff = require(script.Parent.Buff)
local Outfit = require(script.Parent.Outfit)
local Najimi = require(script.Parent.Najimi) :: any
-- icon: 素材の絵の並び（横5・縦3、左上から）。16 からは二章の絵（items2）、31 からは三章（items3）、46 からは四章（items4）
F.items = {
	kami = { name = "煤けた形代", from = "形代", icon = 1 }, tsume = { name = "餓鬼の爪", from = "餓鬼", icon = 2 }, hone = { name = "傘の骨", from = "唐傘", icon = 3 },
	abura = { name = "破れ油紙", from = "唐傘", icon = 4 }, ke = { name = "鎌鼬の尾毛", from = "鎌鼬", icon = 5 }, kama = { name = "鎌の刃", from = "鎌鼬", icon = 6 },
	byo = { name = "鉄錆の鋲", from = "赤鬼", icon = 7 }, nuno = { name = "野良着の切れ端", from = "赤鬼", icon = 8 }, tsuno = { name = "赤鬼の角", from = "赤鬼（角を折ると増える）", icon = 9 }, tama = { name = "玉鋼", from = "唐傘・鎌鼬・赤鬼など", icon = 10 },
	ware = { name = "割れ木魚", from = "木魚", icon = 16 }, fusa = { name = "撥の房", from = "木魚", icon = 17 }, kuroba = { name = "鴉の黒羽", from = "烏天狗", icon = 18 }, kuchi = { name = "鴉の嘴", from = "烏天狗", icon = 19 }, sarashi = { name = "晒の切れ端", from = "一本だたら", icon = 20 },
	kana = { name = "鎚の鉄塊", from = "一本だたら", icon = 21 }, obi = { name = "焼けた鉄帯", from = "一本だたら", icon = 23 }, kane = { name = "鐘の欠片", from = "大天狗", icon = 22 }, hane = { name = "天狗の風切羽", from = "大天狗", icon = 24 }, hashi = { name = "天狗の嘴", from = "大天狗", icon = 25 },
	ago = { name = "河童の嘴", from = "河童", icon = 31 }, kora = { name = "河童の甲羅", from = "河童", icon = 32 }, sara = { name = "皿の水", from = "河童", icon = 33 }, doro = { name = "田の泥", from = "泥田坊", icon = 34 }, wara = { name = "古い藁束", from = "泥田坊", icon = 35 },
	kawa = { name = "蝦蟇の皮", from = "大蝦蟇", icon = 36 }, shiro = { name = "蝦蟇の白玉", from = "大蝦蟇", icon = 37 }, ami = { name = "沈んだ網", from = "大蝦蟇", icon = 38 }, kagi = { name = "牛鬼の鉤爪", from = "牛鬼", icon = 39 }, ore = { name = "欠けた角", from = "牛鬼", icon = 40 },
	kire = { name = "針の刺さった晒", from = "一反木綿", icon = 46 }, ito = { name = "木綿糸の束", from = "一反木綿", icon = 47 }, te = { name = "人形の木の手", from = "糸繰り人形", icon = 48 }, men = { name = "割れた人形の面", from = "糸繰り人形", icon = 49 }, kuri = { name = "繰り糸", from = "糸繰り人形", icon = 50 },
	goke = { name = "土蜘蛛の剛毛", from = "土蜘蛛", icon = 51 }, kiba = { name = "土蜘蛛の牙", from = "土蜘蛛", icon = 52 }, tsuchi = { name = "根の絡む土", from = "土蜘蛛", icon = 53 }, kinuito = { name = "絹の白糸", from = "絡新婦", icon = 54 }, ashi = { name = "絡新婦の脚", from = "絡新婦", icon = 55 },
	aka = { name = "短冊の赤紙", from = "提灯お化け", icon = 61 }, takeb = { name = "提灯の竹骨", from = "提灯お化け", icon = 62 }, hizara = { name = "煤けた火皿", from = "提灯お化け", icon = 63 }, gen = { name = "三味線の弦", from = "三味長老", icon = 64 }, bachi = { name = "欠けた撥", from = "三味長老", icon = 65 },
	nagae = { name = "金具の漆木", from = "朧車", icon = 66 }, ya = { name = "焦げた輻", from = "朧車", icon = 67 }, sudare = { name = "簾の切れ", from = "朧車", icon = 68 }, kanzashi = { name = "鼈甲の簪", from = "骨女", icon = 69 }, hanagara = { name = "椿柄の布", from = "骨女", icon = 70 },
	kubinuno = { name = "墨染みの布", from = "布人", icon = 91 }, kurotsume = { name = "黒い爪", from = "布人", icon = 92 }, tegata = { name = "手形の紙", from = "手障子", icon = 93 }, san = { name = "折れた桟", from = "手障子", icon = 94 }, nawa = { name = "荒縄", from = "家主", icon = 95 },
	hashira = { name = "焦げた柱", from = "家主", icon = 96 }, yarecho = { name = "破れ提灯", from = "家主", icon = 97 }, kukuri = { name = "縄巻きの骨", from = "がしゃどくろ", icon = 98 }, okuba = { name = "大きな奥歯", from = "がしゃどくろ", icon = 99 }, aotama = { name = "青い玉の骨", from = "がしゃどくろ", icon = 100 },
	-- 七章（items9）
	hisyaku = { name = "底の抜けた柄杓", from = "船幽霊", icon = 106 }, amigasa = { name = "破れた笠", from = "船幽霊", icon = 107 }, monawa = { name = "海藻の縄", from = "船幽霊", icon = 108 }, tsugikora = { name = "金継ぎの甲羅", from = "化け蟹", icon = 109 }, tsuchibasami = { name = "槌の鋏", from = "化け蟹", icon = 110 },
	tsuribari = { name = "錆びた釣り針", from = "磯撫で", icon = 111 }, sameba = { name = "磨り減った歯", from = "磯撫で", icon = 112 }, mori = { name = "折れた銛", from = "磯撫で", icon = 113 }, ukidama = { name = "網の浮き玉", from = "海坊主", icon = 114 }, fujiishi = { name = "フジツボの石", from = "海坊主", icon = 115 }, kakuto = { name = "割れた角灯", from = "海坊主", icon = 116 },
	-- 八章（items10）
	kakeoke = { name = "欠けた湯桶", from = "垢嘗め", icon = 121 }, yufuda = { name = "湯札", from = "垢嘗め", icon = 122 }, tenugui = { name = "古い手拭い", from = "垢嘗め", icon = 123 }, kagamikake = { name = "曇った鏡の欠片", from = "雲外鏡", icon = 124 }, kagamifusa = { name = "鏡の房", from = "雲外鏡", icon = 125 },
	konoha = { name = "木の葉の銭", from = "化け狸", icon = 126 }, chagama = { name = "茶釜の蓋", from = "化け狸", icon = 127 }, tanukige = { name = "狸の尾毛", from = "化け狸", icon = 128 }, nuege = { name = "縞の毛皮", from = "鵺", icon = 129 }, nueuroko = { name = "黒い鱗", from = "鵺", icon = 130 }, kaminarizume = { name = "雷の焦げ爪", from = "鵺", icon = 131 },
	-- 陽子編一章（items11）
	enpitsu = { name = "束ねた鉛筆", from = "四つ脚", icon = 136 }, hikite = { name = "引き出しの取っ手", from = "四つ脚", icon = 137 }, suminawa = { name = "墨の縄", from = "点呼", icon = 138 }, dento = { name = "電灯の欠片", from = "点呼", icon = 139 },
	yakepeji = { name = "焼けた頁", from = "点呼", icon = 140 }, waregane = { name = "割れた鐘", from = "点呼", icon = 141 },
	-- 陽子編二章（items11 の続き）
	gomuzoko = { name = "すり減ったゴム底", from = "上履き", icon = 144 }, hokirenuno = { name = "跳び箱の布", from = "跳び箱", icon = 145 }, kidan = { name = "木の段", from = "跳び箱", icon = 146 },
	otokara = { name = "音符の殻", from = "音符の虫", icon = 151 }, gosen = { name = "五線の糸", from = "音符の虫", icon = 152 }, gakufu = { name = "譜面の切れ端", from = "大きな音符の虫", icon = 153 }, kakekagi = { name = "欠けた鍵", from = "夜鳴き", icon = 154 }, pgen = { name = "ピアノの弦", from = "夜鳴き", icon = 155 }, gentsuchi = { name = "弦の槌", from = "夜鳴き", icon = 156 },
	danita = { name = "古い段板", from = "段数え", icon = 147 }, furukugi = { name = "曲がった釘", from = "段数え", icon = 148 }, sumiki = { name = "墨の付いた木片", from = "段数え", icon = 149 },
	-- 催しの討伐だけの品（items6）
	kinba = { name = "獅子の金歯", from = "大獅子", icon = 76 }, karakusa = { name = "唐草の布", from = "大獅子", icon = 77 }, hatsuhi = { name = "初日の欠片", from = "大獅子", icon = 78 },
} :: { [string]: { name: string, from: string, icon: number } }
F.itemOrder = { "kami", "tsume", "hone", "abura", "ke", "kama", "byo", "nuno", "tsuno", "tama",
	"ware", "fusa", "kuroba", "kuchi", "sarashi", "kana", "obi", "kane", "hane", "hashi", "ago", "kora", "sara", "doro", "wara", "kawa", "shiro", "ami", "kagi", "ore", "kire", "ito", "te", "men", "kuri", "goke", "kiba", "tsuchi", "kinuito", "ashi", "aka", "takeb", "hizara", "gen", "bachi", "nagae", "ya", "sudare", "kanzashi", "hanagara", "kubinuno", "kurotsume", "tegata", "san", "nawa", "hashira", "yarecho", "kukuri", "okuba", "aotama", "kinba", "karakusa", "hatsuhi" }
F.drops = { katashiro = { kami = 1 }, gaki = { tsume = 1 }, karakasa = { hone = 2, abura = 1, tama = 1 }, kamaitachi = { ke = 2, kama = 1, tama = 2 }, oni = { byo = 3, nuno = 2, tsuno = 1, tama = 5 },
	mokugyo = { ware = 1, fusa = 1 }, karasu = { kuroba = 2, kuchi = 1, tama = 1 }, datara = { kana = 2, obi = 1, sarashi = 2, tama = 3 }, tengu = { hane = 3, hashi = 1, kane = 2, tama = 6 },
	kappa = { sara = 1, kora = 1, ago = 1, tama = 1 }, dorotabo = { doro = 1, wara = 1 }, gama = { kawa = 2, shiro = 1, ami = 2, tama = 3 }, ushioni = { kagi = 3, ore = 1, tama = 7 },
	momen = { kire = 1, ito = 1 }, ningyo = { te = 1, men = 1, kuri = 1, tama = 1 }, tsuchigumo = { goke = 2, kiba = 1, tsuchi = 2, tama = 3 }, jorogumo = { kinuito = 3, ashi = 1, tama = 8 },
	chochin = { aka = 1, takeb = 1, hizara = 1 }, shamisen = { gen = 2, bachi = 1, tama = 1 }, oboro = { nagae = 2, ya = 2, sudare = 1, tama = 3 }, honeonna = { kanzashi = 1, hanagara = 3, tama = 9 },
	nunobito = { kubinuno = 1, kurotsume = 1 }, teshoji = { tegata = 1, san = 2, tama = 1 }, yanushi = { hashira = 2, yarecho = 1, nawa = 2, tama = 3 }, gashadokuro = { kukuri = 3, okuba = 1, aotama = 1, tama = 10 },
	funayurei = { hisyaku = 1, amigasa = 1, monawa = 1 }, bakegani = { tsugikora = 1, tsuchibasami = 1, tama = 1 }, isonade = { tsuribari = 2, sameba = 1, mori = 2, tama = 3 }, umibozu = { ukidama = 3, fujiishi = 2, kakuto = 1, tama = 11 },
	akaname = { kakeoke = 1, yufuda = 1, tenugui = 1 }, bakedanuki = { konoha = 3, chagama = 1, tanukige = 2, tama = 3 }, ungaikyo = { kagamikake = 2, kagamifusa = 1, tama = 3 }, nue = { nuege = 3, nueuroko = 2, kaminarizume = 1, tama = 12 },
	yotsuashi = { enpitsu = 1, hikite = 1, tama = 1 }, kageboshi = { tama = 2 }, tenko = { yakepeji = 3, suminawa = 2, dento = 2, waregane = 1, tama = 13 },
	onpumushi = { otokara = 1, gosen = 1 }, onpuren = { gakufu = 1 }, yopiano = { pgen = 3, gentsuchi = 2, kakekagi = 1, tama = 15 },
	uwabaki = { gomuzoko = 1 }, tobibako = { hokirenuno = 1, kidan = 2, tama = 3 }, danhen = {}, dankazoe = { danita = 3, furukugi = 2, sumiki = 1, tama = 14 },
	shishi = { kinba = 2, karakusa = 3, hatsuhi = 1, tama = 8 } } :: { [string]: { [string]: number } }
-- 無銘を 100 とした、攻め・崩し・気・速さ。len: 刃の長さ(m)、main: 鍛える時に使う素材
F.swords = {
	mumei = { name = "無銘", from = "六郎太", atk = 100, post = 100, gain = 100, speed = 100, len = 0.72, main = "kami", line = "名も無い、まっすぐな刀。", trait = "癖が無く、扱いやすい", cost = {} },
	shiranagashi = { name = "白流し", from = "形代", atk = 92, post = 80, gain = 130, speed = 112, len = 0.72, main = "kami", line = "流した人形の、白をまとう。", trait = "避けた直後の一太刀が、一倍半になる", cost = { kami = 6, tama = 2 } },
	uemura = { name = "飢村", from = "餓鬼", atk = 108, post = 100, gain = 90, speed = 100, len = 0.66, main = "tsume", line = "欠けた椀の、続きを喰らう。", trait = "妖怪を祓うたび、体力が少し戻る", cost = { tsume = 5, tama = 3 } },
	honeshigure = { name = "骨時雨", from = "唐傘", atk = 104, post = 140, gain = 90, speed = 94, len = 0.70, main = "hone", line = "降りやまない、骨の雨。", trait = "溜めなくても、敵の守りを割る", cost = { hone = 6, abura = 2, tama = 4 } },
	tsujikaze = { name = "辻風", from = "鎌鼬", atk = 112, post = 90, gain = 120, speed = 110, len = 0.68, main = "ke", line = "三番目の風が、薬を忘れた。", trait = "三太刀目のあと、遅れて風が斬る", cost = { ke = 4, kama = 2, tama = 6 } },
	yakusoku = { name = "約束", from = "赤鬼", atk = 128, post = 130, gain = 100, speed = 88, len = 0.80, main = "byo", line = "帰ると言った、その重さ。", trait = "溜め切ると、地割れが前へ走る", cost = { tsuno = 3, byo = 8, nuno = 4, tama = 10 } },
	nureba = { name = "濡羽", from = "烏天狗", atk = 96, post = 80, gain = 115, speed = 118, len = 0.78, main = "kuroba", line = "一太刀ごとに、羽が一枚ずつ濡れる。", trait = "同じ相手を斬り続けるほど、傷が深くなる", cost = { kuroba = 8, kuchi = 3, tama = 6 } },
	yamaoroshi = { name = "山颪", from = "大天狗", atk = 122, post = 150, gain = 90, speed = 86, len = 0.80, main = "hane", line = "山から下りる風に、道をあけよ。", trait = "見切ると、突風がまわりの敵を吹き飛ばす", cost = { hane = 6, hashi = 2, kane = 4, tama = 10 } },
	mizukagami = { name = "水鏡", from = "河童と大蝦蟇", atk = 110, post = 95, gain = 125, speed = 106, len = 0.76, main = "sara", line = "覗いた顔が、先に斬る。", trait = "攻撃をかわすと、水の影が斬り返す", cost = { sara = 5, kora = 3, shiro = 2, tama = 8 } },
	yonaki = { name = "夜泣き", from = "牛鬼", atk = 118, post = 110, gain = 100, speed = 102, len = 0.74, main = "kagi", line = "泣きやまぬ夜が、八つの脚で来る。", trait = "毒が回り、八太刀目で弾ける", cost = { kagi = 8, ore = 2, tama = 12 } },
	hataori = { name = "機織", from = "絡新婦", atk = 116, post = 100, gain = 112, speed = 108, len = 0.75, main = "kinuito", line = "待つ糸は、切れるまで張りつめる。", trait = "掛けた糸を、溜め斬りで一度に締める", cost = { kinuito = 6, ashi = 3, kuri = 3, tama = 14 } },
	hyoka = { name = "氷華", from = "骨女", atk = 120, post = 102, gain = 116, speed = 107, len = 0.8, main = "hanagara", line = "散ることを忘れた花が、いちばん冷たい。", trait = "斬った所に氷の椿が咲き、溜め斬りで一度に砕ける", cost = { hanagara = 6, kanzashi = 2, bachi = 3, tama = 16 } },
	yatsuka = { name = "八握", from = "土蜘蛛", atk = 122, post = 138, gain = 98, speed = 94, len = 0.72, main = "goke", line = "まつろわぬ者は、地の底で数を待つ。", trait = "斬った所の地が割れ、溜め斬りで岩の爪が一度に突き上がる", cost = { goke = 5, kiba = 2, tsuchi = 4, tama = 12 } },
	wadachi = { name = "轍", from = "朧車", atk = 124, post = 118, gain = 104, speed = 98, len = 0.78, main = "nagae", line = "帰り道だけが、燃えている。", trait = "斬った所に轍が残り、溜め斬りで火の車輪が駆け抜ける", cost = { nagae = 6, ya = 5, sudare = 2, tama = 16 } },
	shirasawari = { name = "白障", from = "手障子", outfit = "uragoromo", atk = 119, post = 106, gain = 118, speed = 110, len = 0.80, main = "san", line = "向こうで、誰かが手をついている。", trait = "斬った所に障子が浮かび、溜め斬りで影の手が一度に伸びる", cost = {}, how = "第六章を終えるともらえる" },
	muen = { name = "無縁", from = "がしゃどくろ", atk = 130, post = 140, gain = 98, speed = 92, len = 0.79, main = "kukuri", line = "弔う者のない骨が、寄り合って立つ。", trait = "斬った所に鬼火が残り、溜め斬りで肋骨が閉じる", cost = { kukuri = 6, okuba = 2, aotama = 2, tama = 20 } },
	kaeribi = { name = "返り灯", from = "海坊主", atk = 127, post = 124, gain = 108, speed = 98, len = 0.84, main = "ukidama", line = "帰る船が来る、その夜まで。", trait = "斬るたび灯りが強くなり、溜め斬りで灯台の光がひと巡りする", cost = { ukidama = 6, fujiishi = 3, kakuto = 2, tama = 22 } }, -- 七章
	kumoi = { name = "雲居", from = "鵺", atk = 130, post = 128, gain = 109, speed = 98, len = 0.84, main = "nuege", line = "呼ばれた名は、もう雲の下にある。", trait = "三太刀で猿・虎・蛇が一つずつ憑き、溜め斬りで一度に走る。三つ揃うと雷が落ちる", cost = { nuege = 6, nueuroko = 3, kaminarizume = 2, tama = 24 } }, -- 八章
	yugane = { name = "夕鐘", from = "点呼", atk = 131, post = 130, gain = 110, speed = 97, len = 0.84, main = "yakepeji", line = "返事のない名を、まだ呼んでいる。", trait = "斬るたび焼けた頁が身を巡り、溜め斬りで下校の鐘が鳴って、輪が三重に広がる", cost = { yakepeji = 6, suminawa = 4, waregane = 2, tama = 26 } }, -- 陽子編一章
	jusanya = { name = "十三夜", from = "段数え", atk = 132, post = 126, gain = 110, speed = 100, len = 0.83, main = "danita", line = "満ちる二日前の月が、いちばん長く数える。", trait = "十三太刀目で、月の輪が走る。溜め斬りは、数を三つ進める", cost = { danita = 6, furukugi = 4, sumiki = 2, tama = 28 } }, -- およう編二章
	meigen = { name = "鳴弦", from = "夜鳴き", atk = 122, post = 118, gain = 118, speed = 100, len = 0.86, main = "pgen", line = "弾く人のいない夜にも、弦は鳴りたがっている。", trait = "光が刃の先に着く時に斬ると、音が重なる。溜め斬りで放つ", cost = { pgen = 6, gentsuchi = 4, kakekagi = 2, tama = 30 } }, -- およう編三章
	-- gift: 打つのではなく、もらう刀
	-- 伝説の四振り（百灯の塔）。素にした三本の気を一つずつ継ぐ
	kaminari = { name = "神鳴", from = "百灯の塔", gift = true, atk = 138, post = 116, gain = 118, speed = 108, len = 0.86, main = "ke", line = "八つの太鼓が鳴り終わるまで、空は閉じない。", trait = "締めの太刀のあと、雷が落ちる。斬るたび太鼓が鳴り、溜め斬りで八つの雷が一度に落ちる", cost = {}, how = "百灯の塔の巫女が打つ" },
	naraku = { name = "奈落", from = "百灯の塔", gift = true, atk = 148, post = 160, gain = 98, speed = 90, len = 0.88, main = "goke", line = "底の底にも、まだ燃えているものがある。", trait = "見切ると突風が吹き荒れる。斬るたび地の底の力が溜まり、溜め斬りで青い火の柱が走る", cost = {}, how = "百灯の塔の巫女が打つ" },
	namidaame = { name = "涙雨", from = "百灯の塔", gift = true, atk = 132, post = 102, gain = 124, speed = 116, len = 0.84, main = "hanagara", line = "泣いていたのは、空ではなかった。", trait = "同じ相手を斬り続けるほど深くなる。斬るたび花が散り、溜め斬りで花吹雪が渦を巻く", cost = {}, how = "百灯の塔の巫女が打つ" },
	ieji = { name = "家路", from = "百灯の塔", gift = true, atk = 142, post = 134, gain = 110, speed = 98, len = 0.86, main = "nagae", line = "灯りが一つあれば、道はまだ続いている。", trait = "溜め切ると地割れが走る。斬るたび灯りが強くなり、溜め斬りで炎の車輪が駆け抜ける", cost = {}, how = "百灯の塔の巫女が打つ" },
	yuibi = { name = "結灯", from = "開発者", gift = true, atk = 116, post = 102, gain = 114, speed = 106, len = 0.75, main = "abura", line = "消えた灯りを、もう一度、結ぶ。", trait = "斬った所に灯籠がともり、溜め斬りで一度に飛んで、体力が戻る", cost = {}, how = "里の開発者からもらう" },
	-- 着せ替えに付いてくる刀。outfit: その衣を持つ人だけの刀。ほかの刀と同じに鍛えられる
	kyubi = { name = "九つ火", from = "九尾", outfit = "kyubi", atk = 114, post = 100, gain = 115, speed = 108, len = 0.72, main = "ke", line = "九つともれば、千年が来る。", trait = "斬るたび狐火がともり、九つで飛ぶ", cost = {}, how = "九尾の衣に付いてくる" },
	pc = { name = "電脳帖", from = "開発者", outfit = "kaihatsu", atk = 118, post = 104, gain = 114, speed = 106, len = 3.3, main = "kami", line = "書き換えれば、世のほうが間違う。", trait = "打ち込むたびバグが溜まり、溜め打ちで一度に落ちる", cost = {}, how = "開発者だけが持つ" },
	guren = { name = "紅蓮の刀", from = "紅蓮", outfit = "guren", atk = 120, post = 112, gain = 110, speed = 104, len = 0.72, main = "tsuno", line = "鎮めた火ほど、深く燃える。", trait = "斬った所に溶けた傷が残り、溜め斬りで炎の柱が噴き上がる", cost = {}, how = "紅蓮の衣に付いてくる" },
	mukaebi = { name = "迎え火", from = "妖狐", outfit = "kitsunebi", atk = 118, post = 102, gain = 113, speed = 108, len = 0.72, main = "ke", line = "面の内側で、まだ誰かが灯りを持っている。", trait = "斬った所に狐火が残り、溜め斬りで一度に燃え上がる", cost = {}, how = "妖狐の衣に付いてくる" },
	hatsuhi = { name = "初日", from = "大獅子", outfit = "shogatsu", atk = 118, post = 104, gain = 112, speed = 106, len = 0.74, main = "karakusa", line = "明けない夜を、獅子が振りはらう。", trait = "斬るたび刃が熱を持ち、溜め斬りで光が走る", cost = {}, how = "正月の討伐でもらえる" },
} :: { [string]: any }
F.swordOrder = { "mumei", "shiranagashi", "uemura", "honeshigure", "tsujikaze", "yakusoku", "nureba", "yamaoroshi", "mizukagami", "yonaki", "hataori", "yatsuka", "hyoka", "wadachi", "shirasawari", "muen", "yuibi", "kyubi", "guren", "hatsuhi" }
if require(script.Parent.Config).ch7 then table.insert(F.swordOrder, 17, "kaeribi") end
if (require(script.Parent.Config) :: any).ch8 then table.insert(F.swordOrder, 18, "kumoi") end
if (require(script.Parent.Config) :: any).yo1 then table.insert(F.swordOrder, 19, "yugane") end
if (require(script.Parent.Config) :: any).yo2 then table.insert(F.swordOrder, 20, "jusanya") end
if (require(script.Parent.Config) :: any).yo3 then table.insert(F.swordOrder, 21, "meigen") end
if (require(script.Parent.Config) :: any).tou then for _, k in { "kaminari", "naraku", "namidaame", "ieji" } do table.insert(F.swordOrder, (table.find(F.swordOrder, "yuibi") :: number), k) end end
if (require(script.Parent.Config) :: any).kitsunebi then table.insert(F.swordOrder, (table.find(F.swordOrder, "guren") :: number) + 1, "mukaebi") end
if require(script.Parent.Config).ch7 then for _, k in { "hisyaku", "amigasa", "monawa", "tsugikora", "tsuchibasami", "tsuribari", "sameba", "mori", "ukidama", "fujiishi", "kakuto" } do table.insert(F.itemOrder, #F.itemOrder - 2, k) end end
if (require(script.Parent.Config) :: any).ch8 then for _, k in { "kakeoke", "yufuda", "tenugui", "kagamikake", "kagamifusa", "konoha", "chagama", "tanukige", "nuege", "nueuroko", "kaminarizume" } do table.insert(F.itemOrder, #F.itemOrder - 2, k) end end
if (require(script.Parent.Config) :: any).yo1 then for _, k in { "enpitsu", "hikite", "suminawa", "dento", "yakepeji", "waregane" } do table.insert(F.itemOrder, #F.itemOrder - 2, k) end end
if (require(script.Parent.Config) :: any).yo2 then for _, k in { "gomuzoko", "hokirenuno", "kidan", "danita", "furukugi", "sumiki" } do table.insert(F.itemOrder, #F.itemOrder - 2, k) end end
if (require(script.Parent.Config) :: any).yo3 then for _, k in { "otokara", "gosen", "gakufu", "kakekagi", "pgen", "gentsuchi" } do table.insert(F.itemOrder, #F.itemOrder - 2, k) end end
F.top = 5 -- 鍛えられる回数
F.charms = {
	migawari = { name = "身代わり札", icon = 11, trait = "受ける傷が、一割二分減る", cost = { kami = 5, nuno = 1 } },
	kakewan = { name = "欠け椀", icon = 12, trait = "水で戻る体力が、三割増える", cost = { tsume = 4, tama = 1 } },
	aburabukuro = { name = "油紙の守り袋", icon = 13, trait = "奥義の気が、三割たまった所から始まる", cost = { abura = 3, ke = 1 } },
	kebusa = { name = "毛房の根付", icon = 14, trait = "無双の時間が、三秒伸びる", cost = { ke = 4, kama = 1 } },
	byowa = { name = "鋲の腕輪", icon = 15, trait = "体力の上限が、二十五増える", cost = { byo = 5, tama = 2 } },
	kodaiko = { name = "小太鼓", icon = 26, trait = "見切った時にたまる気が、五割増える", cost = { ware = 4, fusa = 2 } },
	hanekazari = { name = "黒羽の飾り", icon = 27, trait = "避けた時にたまる気が、二倍になる", cost = { kuroba = 6, fusa = 1 } },
	tsurigane = { name = "小さな釣鐘", icon = 28, trait = "敵の体勢を崩す力が、一割二分上がる", cost = { kane = 2, kana = 2 } },
	juzu = { name = "数珠", icon = 29, trait = "斬ってたまる気が、一割五分増える", cost = { ware = 5, sarashi = 2 } },
	fumi = { name = "了念の文", icon = 30, trait = "倒れる傷を、一度だけこらえる", cost = { hashi = 1, sarashi = 3, tama = 4 } },
	mizusuzu = { name = "井戸の鈴", icon = 41, trait = "見切れる間が、少し長くなる", cost = { shiro = 1, ami = 2 } },
	yanagi = { name = "柳の木札", icon = 42, trait = "体力が三割を切ると、攻めが二割上がる", cost = { wara = 5, ago = 2 } },
	hisago = { name = "瓢箪", icon = 43, trait = "持てる水が、一つ増える", cost = { sara = 4, wara = 2 } },
	kamihimo = { name = "黒髪の組紐", icon = 44, trait = "戦いの間、体力が少しずつ戻る", cost = { ore = 1, ami = 3 } },
	kozuchi = { name = "六の字の小槌", icon = 45, trait = "攻めが、八分上がる", cost = { ore = 2, kagi = 4, tama = 6 } },
	mayu = { name = "繭玉", icon = 56, trait = "糸や泥に捕まっても、半分の時間でほどける", cost = { ito = 4, kinuito = 1 } },
	tsuge = { name = "舟形の杼", icon = 57, trait = "太刀が、六分速くなる", cost = { te = 3, kuri = 3, tama = 4 } },
	hariyama = { name = "南瓜の針山", icon = 58, trait = "溜め斬りの傷が、二割増える", cost = { kire = 5, goke = 2 } },
	hasami = { name = "裁ち鋏", icon = 59, trait = "体勢を崩した敵への傷が、一割五分増える", cost = { kiba = 2, men = 3, tama = 5 } },
	kumihimo = { name = "紅白の組紐", icon = 60, trait = "奥義の気が、二割たまった所から始まり、無双も二秒伸びる", cost = { kinuito = 3, ashi = 1, tama = 6 } },
	kochochin = { name = "小提灯の根付", icon = 71, trait = "駆ける息が、五割長く続く", cost = { aka = 4, takeb = 3 } },
	tekagami = { name = "手鏡", icon = 72, trait = "奥義のあと、気が一割五分のこる", cost = { hizara = 3, sudare = 2, tama = 4 } },
	yukibana = { name = "雪の結晶", icon = 73, trait = "足が、八分速くなる", cost = { gen = 5, hanagara = 2 } },
	tsubaki = { name = "椿の飾り", icon = 74, trait = "見切ったあと、五秒のあいだ攻めが二割上がる", cost = { hanagara = 4, bachi = 3, tama = 5 } },
	kushi = { name = "蒔絵の櫛", icon = 75, trait = "無双のあいだ、受ける傷が、四割減る", cost = { kanzashi = 2, nagae = 4, tama = 6 } },
	kodoro = { name = "小さな灯籠", icon = 101, trait = "持てる水が一つ増え、戻る体力も一割五分増える", cost = { yarecho = 2, hashira = 2 } },
	mukifuda = { name = "字の無い木札", icon = 102, trait = "攻めと、体勢を崩す力が、六分ずつ上がる", cost = { san = 6, nawa = 3, tama = 5 } },
	menpu = { name = "白い面布", icon = 103, trait = "避けた時の気が八割増え、足も五分速くなる", cost = { kubinuno = 6, kurotsume = 3 } },
	akasuzu = { name = "赤紐の鈴", icon = 104, trait = "見切れる間が少し延び、見切った時の気が三割増える", cost = { tegata = 5, okuba = 1, tama = 6 } },
	kojizo = { name = "小さな地蔵", icon = 105, trait = "体力の上限が十五増え、受ける傷が八分減る", cost = { kukuri = 3, aotama = 1, tama = 7 } },
	kaerifuda = { name = "帰り札", icon = 117, trait = "体力が三割を切ると、攻めが一割五分上がり、体力も少しずつ戻る", cost = { hisyaku = 4, amigasa = 3, tama = 4 } },
	kobune = { name = "赤紐の小舟", icon = 118, trait = "足が六分、太刀が四分速くなる", cost = { monawa = 5, mori = 2, tama = 5 } },
	kaisuzu = { name = "貝の鈴", icon = 119, trait = "見切れる間が少し延び、避けた時の気が五割増える", cost = { tsugikora = 4, tsuribari = 3, tama = 6 } },
	kohaku = { name = "琥珀の守り袋", icon = 120, trait = "奥義の気が二割たまった所から始まり、奥義のあとも一割のこる", cost = { tsuchibasami = 3, sameba = 1, fujiishi = 1, tama = 8 } },
	migigushi = { name = "右梳きの櫛", icon = 132, trait = "太刀が五分速くなり、体勢を崩した敵への傷が一割増える", cost = { tenugui = 5, kagamifusa = 1, tama = 5 } },
	hashimori = { name = "橋大工の守り袋", icon = 133, trait = "受ける傷が、一割減り、糸や泥に捕まっても早くほどける", cost = { kakeoke = 5, chagama = 1, tama = 5 } },
	amebukuro = { name = "飴の小袋", icon = 134, trait = "水で戻る体力が二割増え、駆ける息が三割長く続く", cost = { konoha = 5, yufuda = 4 } },
	kumisuzu = { name = "組紐の鈴", icon = 135, trait = "見切れる間が少し延び、見切ったあとの五秒、攻めが一割上がる", cost = { kagamikake = 3, nuege = 2, tama = 8 } },
	konbukuro = { name = "藍の守り袋", icon = 142, trait = "体力の上限が十増え、持てる水が一つ増える", cost = { enpitsu = 5, hikite = 3, tama = 5 } },
	onsa = { name = "古い音叉", icon = 157, trait = "斬ってたまる気が一割増え、体勢を崩す力が六分上がる", cost = { otokara = 5, gosen = 4, gakufu = 3, tama = 7 } }, -- およう編三章
	hikimo = { name = "揃いの履き紐", icon = 150, trait = "足が六分速くなり、避けた時の気が三割増える", cost = { gomuzoko = 6, hokirenuno = 2, tama = 6 } },
	tekane = { name = "手振りの鐘", icon = 143, trait = "避けた時の気が五割増え、体勢を崩す力も六分上がる", cost = { waregane = 1, dento = 3, tama = 8 } },
} :: { [string]: any }
F.charmOrder = { "migawari", "kakewan", "aburabukuro", "kebusa", "byowa", "kodaiko", "hanekazari", "tsurigane", "juzu", "fumi", "mizusuzu", "yanagi", "hisago", "kamihimo", "kozuchi", "mayu", "tsuge", "hariyama", "hasami", "kumihimo", "kochochin", "tekagami", "yukibana", "tsubaki", "kushi", "kodoro", "mukifuda", "menpu", "akasuzu", "kojizo" }
if require(script.Parent.Config).ch7 then for _, k in { "kaerifuda", "kobune", "kaisuzu", "kohaku" } do table.insert(F.charmOrder, k) end end
if (require(script.Parent.Config) :: any).ch8 then for _, k in { "migigushi", "hashimori", "amebukuro", "kumisuzu" } do table.insert(F.charmOrder, k) end end
if (require(script.Parent.Config) :: any).yo1 then for _, k in { "konbukuro", "tekane" } do table.insert(F.charmOrder, k) end end
if (require(script.Parent.Config) :: any).yo2 then table.insert(F.charmOrder, "hikimo") end
if (require(script.Parent.Config) :: any).yo3 then table.insert(F.charmOrder, "onsa") end
local Tou = require(script.Parent.Tou) :: any
if Tou.on then -- 百灯の塔の、伝説の素材。絵は items14（利用者の一枚が届いてから）
	for i, k in Tou.itemOrder do (F.items :: any)[k] = { name = Tou.items[k], from = "百灯の塔", icon = 165 + i }; table.insert(F.itemOrder, #F.itemOrder - 2, k) end
end
-- 絵の置き場：{ 画像の名, 左, 上 }
function F.pic(id: string): (string, number, number)
	local i = (F.items[id] or F.charms[id]).icon - 1
	return ({ "items", "items2", "items3", "items4", "items5", "items6", "items7", "items9", "items10", "items11", "items13", "items14" })[i // 15 + 1], i % 5 * 192, i % 15 // 5 * 192
end
-- 次に鍛えるのに要る素材
function F.up(id: string, lv: number): { [string]: number }
	return { [F.swords[id].main] = lv + 1, tama = lv + 2 }
end
function F.enough(mat: { [string]: number }, cost: { [string]: number }): boolean
	for k, n in cost do if (mat[k] or 0) < n then return false end end
	return true
end
export type Stats = { hand: number, blade: string, lv: number, charm: string, atk: number, post: number, gain: number, speed: number, hp: number, guard: number, heal: number, start: number, musou: number, len: number, parry: number, dodge: number, water: number, last: boolean, regen: number, wide: number, edge: number, free: number, deep: number, split: number, breath: number, keep: number, bloom: number, hold: number, foot: number, crit: number, steady: boolean }
function F.stats(id: string?, lv: number?, charm: string?): Stats
	local b = id and F.swords[id] and id or "mumei"
	local s, l, c = F.swords[b], lv or 0, charm or ""
	return { hand = 1, blade = b, lv = l, charm = c, atk = (s.atk + 5 * l) / 100 * (c == "kozuchi" and 1.08 or c == "mukifuda" and 1.06 or 1), post = s.post / 100 * (c == "tsurigane" and 1.12 or (c == "mukifuda" or c == "tekane" or c == "onsa") and 1.06 or 1), gain = s.gain / 100 * (c == "juzu" and 1.15 or c == "onsa" and 1.1 or 1), speed = s.speed / 100 * (c == "tsuge" and 1.06 or c == "kobune" and 1.04 or c == "migigushi" and 1.05 or 1), len = s.len,
		hp = c == "byowa" and 25 or c == "kojizo" and 15 or c == "konbukuro" and 10 or 0, guard = c == "migawari" and 0.88 or c == "kojizo" and 0.92 or c == "hashimori" and 0.9 or 1, heal = c == "kakewan" and 1.3 or c == "amebukuro" and 1.2 or c == "kodoro" and 1.15 or 1, start = c == "aburabukuro" and 30 or (c == "kumihimo" or c == "kohaku") and 20 or 0, musou = c == "kebusa" and 3 or c == "kumihimo" and 2 or 0,
		parry = c == "kodaiko" and 1.5 or c == "akasuzu" and 1.3 or 1, dodge = c == "hanekazari" and 2 or c == "menpu" and 1.8 or (c == "kaisuzu" or c == "tekane") and 1.5 or c == "hikimo" and 1.3 or 1, water = (c == "hisago" or c == "kodoro" or c == "konbukuro") and 1 or 0, last = c == "fumi", regen = c == "kamihimo" and 1.2 or c == "kaerifuda" and 0.5 or 0, wide = c == "mizusuzu" and 0.06 or (c == "akasuzu" or c == "kaisuzu" or c == "kumisuzu") and 0.04 or 0, edge = c == "yanagi" and 1.2 or c == "kaerifuda" and 1.15 or 1, free = (c == "mayu" or c == "hashimori") and 0.5 or 1, deep = c == "hariyama" and 1.2 or 1, split = c == "hasami" and 1.15 or c == "migigushi" and 1.1 or 1, breath = c == "kochochin" and 1.5 or c == "amebukuro" and 1.3 or 1, keep = c == "tekagami" and 0.15 or c == "kohaku" and 0.1 or 0, bloom = c == "tsubaki" and 1.2 or c == "kumisuzu" and 1.1 or 1, hold = c == "kushi" and 0.6 or 1, foot = c == "yukibana" and 1.08 or c == "menpu" and 1.05 or (c == "kobune" or c == "hikimo") and 1.06 or 1, crit = 0, steady = false }
end
function F.of(p: Player): Stats
	local s: any = F.stats(p:GetAttribute("Blade") :: string?, p:GetAttribute("BladeLv") :: number?, p:GetAttribute("Charm") :: string?)
	Najimi.apply(s, p:GetAttribute("Yado")) -- 刀に宿した力
	local t = Outfit.hito(p:GetAttribute("Skin") :: string?) -- 人の持ち味
	s.speed *= t.speed; s.hand = t.hand
	local b = Buff.sum(p) -- 奥義の恵み
	if b then
		for _, k in { "atk", "post", "gain", "speed", "foot", "guard" } do s[k] *= b[k] end
		for _, k in { "regen", "wide", "crit" } do s[k] += b[k] end
		s.steady = b.steady
	end
	return s
end
return F
