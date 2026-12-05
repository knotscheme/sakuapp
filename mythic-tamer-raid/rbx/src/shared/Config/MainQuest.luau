-- メインクエスト：上から順に1つずつ。達成したら豪華な報酬を受け取って次へ（d.mq＝受け取った数）
-- kind：lv＝プレイヤーLv、wave＝どこかのダンジョンの最高WAVE、dun＝WAVE10（ボス）まで行ったダンジョンの数（聖夜以外）、
--       dex＝図鑑の数、hatch＝孵した数、fuse＝融合した数、boss＝倒したボスの数、mlv＝いちばん高いモンスターのLv、
--       dw:<id>＝そのダンジョンの最高WAVE（どちらの難易度でも）、dh:<id>＝そのダンジョンのハードの最高WAVE、
--       db:<id>＝そのダンジョンで倒したボスの数、party＝編成の数、rank＝いちばん高い★、ult＝図鑑のウルトラレアの数
-- 報酬：coin・gem・egg（たまごのランク）・tix（ガチャチケット）
local MQ = {}

-- 7章×10クエストのストーリー。s＝そのクエストのせりふ、intro＝章のはじめの語り
MQ.CH = {
	{
		n = "第1章 緑風の目覚め",
		intro = "草原の精霊ルミナに起こされたあなた。世界のあちこちに「黒い霧」が広がり、モンスターたちが我を忘れて暴れはじめていた――。",
		q = {
			{ n = "旅立ちの朝", s = "ルミナ「目が覚めた？ わたしは草原の精霊ルミナ。まずは草原へ出てみよう！」", d = "始まりの緑風草原で WAVE 3 まで進む", kind = "dw:Grassland", goal = 3, rw = { coin = 1000, gem = 50 } },
			{ n = "はじめての仲間", s = "ルミナ「たまごから生まれた子は、きっとあなたの力になってくれるよ」", d = "たまごを1個孵す", kind = "hatch", goal = 1, rw = { gem = 80, coin = 1000 } },
			{ n = "草原の奥へ", s = "ルミナ「霧が濃いのはもっと奥のほう。気をつけて進もう」", d = "始まりの緑風草原で WAVE 6 まで進む", kind = "dw:Grassland", goal = 6, rw = { gem = 100 } },
			{ n = "チームを組もう", s = "ルミナ「ひとりで戦わなくていいんだよ。仲間といっしょに！」", d = "編成にモンスターを3体入れる", kind = "party", goal = 3, rw = { egg = "silver", gem = 50 } },
			{ n = "強くなる約束", s = "ルミナ「あなたが強くなれば、仲間も安心して戦えるよ」", d = "プレイヤーを Lv 3 にする", kind = "lv", goal = 3, rw = { gem = 100 } },
			{ n = "ざわめく森", s = "ルミナ「…聞こえる？ 森の奥から、大きな足音が近づいてくる」", d = "始まりの緑風草原で WAVE 9 まで進む", kind = "dw:Grassland", goal = 9, rw = { coin = 3000 } },
			{ n = "森の守り主", s = "ルミナ「エルダー・トレントが黒い霧にのまれてる！ 目を覚まさせてあげて！」", d = "始まりの緑風草原のボス（エルダー・トレント）を倒す", kind = "db:Grassland", goal = 1, rw = { egg = "gold", gem = 150 } },
			{ n = "図鑑をひらく", s = "トレント「…助かった。若きテイマーよ、森の仲間たちを知るがよい」", d = "図鑑に5体登録する", kind = "dex", goal = 5, rw = { gem = 150 } },
			{ n = "相棒の成長", s = "ルミナ「いっしょに戦った仲間は、どんどんたくましくなるね」", d = "モンスターを1体 Lv 5 にする", kind = "mlv", goal = 5, rw = { gem = 150, coin = 3000 } },
			{ n = "黒い霧のうわさ", s = "トレント「霧は南の火山からも立ちのぼっておる…。どうか、行ってくれぬか」", d = "始まりの緑風草原で WAVE 15 まで進む", kind = "dw:Grassland", goal = 15, rw = { egg = "gold", gem = 300, tix = 1 } },
		},
	},
	{
		n = "第2章 燃える心",
		intro = "火山のふもとにたどり着いたあなたとルミナ。溶岩の洞窟の奥から、怒りに燃える炎の気配が伝わってくる――。",
		q = {
			{ n = "熱風の洞窟へ", s = "ルミナ「あつっ…！ でも、この奥で誰かが苦しんでる気がする」", d = "灼熱の溶岩洞窟で WAVE 5 まで進む", kind = "dw:Volcano", goal = 5, rw = { gem = 150 } },
			{ n = "炎に負けない", s = "ルミナ「熱さに負けない体をつくろう！」", d = "プレイヤーを Lv 8 にする", kind = "lv", goal = 8, rw = { gem = 150, coin = 5000 } },
			{ n = "ふえる仲間", s = "ルミナ「仲間が多いほど、できることも増えるよ」", d = "たまごを合計5個孵す", kind = "hatch", goal = 5, rw = { gem = 200 } },
			{ n = "マグマの道", s = "ルミナ「足もとの溶岩に気をつけて。この先に大きな炎の力を感じる」", d = "灼熱の溶岩洞窟で WAVE 9 まで進む", kind = "dw:Volcano", goal = 9, rw = { coin = 6000, gem = 100 } },
			{ n = "燃えさかる守護者", s = "イフリート「ぐおおお…！ 霧が…体を焼く…！」", d = "灼熱の溶岩洞窟のボス（マグマ・イフリート）を倒す", kind = "db:Volcano", goal = 1, rw = { egg = "gold", gem = 200 } },
			{ n = "力をひとつに", s = "イフリート「…礼を言う。仲間の力を重ねれば、もっと強くなれるぞ」", d = "モンスターを1回融合する", kind = "fuse", goal = 1, rw = { gem = 250 } },
			{ n = "炎の試練", s = "イフリート「わが炎の試練、受けてみるか！」", d = "灼熱の溶岩洞窟で WAVE 15 まで進む", kind = "dw:Volcano", goal = 15, rw = { gem = 250 } },
			{ n = "図鑑を広げる", s = "ルミナ「いろんな子と出会えたね。図鑑がにぎやかになってきた！」", d = "図鑑に15体登録する", kind = "dex", goal = 15, rw = { gem = 250, coin = 5000 } },
			{ n = "相棒をきたえる", s = "イフリート「よい目をした相棒だ。もっと鍛えてやれ」", d = "モンスターを1体 Lv 12 にする", kind = "mlv", goal = 12, rw = { gem = 300 } },
			{ n = "消えない火種", s = "イフリート「霧は海の底から湧いておる。深海の神殿へ急げ！」", d = "灼熱の溶岩洞窟で WAVE 20 まで進む", kind = "dw:Volcano", goal = 20, rw = { egg = "red", gem = 400, tix = 1 } },
		},
	},
	{
		n = "第3章 深海の祈り",
		intro = "海の底に沈んだ珊瑚の神殿。かつて海を守っていた大いなる竜が、霧の中で眠り続けている――。",
		q = {
			{ n = "海の神殿へ", s = "ルミナ「泡の向こうに神殿が見える…！ 行ってみよう」", d = "深海の珊瑚神殿で WAVE 5 まで進む", kind = "dw:AbyssTemple", goal = 5, rw = { gem = 200 } },
			{ n = "深く、静かに", s = "ルミナ「深い海は心も試される。落ち着いていこうね」", d = "プレイヤーを Lv 12 にする", kind = "lv", goal = 12, rw = { gem = 200, coin = 6000 } },
			{ n = "海のゆりかご", s = "ルミナ「神殿のまわりは、たまごがよく育つみたい」", d = "たまごを合計8個孵す", kind = "hatch", goal = 8, rw = { gem = 250 } },
			{ n = "珊瑚のささやき", s = "???「…だれ…だ…。ここへ…来るな…」", d = "深海の珊瑚神殿で WAVE 9 まで進む", kind = "dw:AbyssTemple", goal = 9, rw = { coin = 8000 } },
			{ n = "眠れる海竜", s = "ルミナ「リヴァイアサン！ 霧に心をうばわれてる！」", d = "深海の珊瑚神殿のボス（リヴァイアサン）を倒す", kind = "db:AbyssTemple", goal = 1, rw = { egg = "red", gem = 200 } },
			{ n = "重なる絆", s = "リヴァイアサン「ありがとう…。絆を重ねた者だけが、霧を払えるのです」", d = "モンスターを合計3回融合する", kind = "fuse", goal = 3, rw = { gem = 300 } },
			{ n = "潮の試練", s = "リヴァイアサン「この海の深さ、あなたに越えられますか？」", d = "深海の珊瑚神殿で WAVE 15 まで進む", kind = "dw:AbyssTemple", goal = 15, rw = { gem = 300 } },
			{ n = "海の図鑑", s = "ルミナ「海の仲間もいっぱい！ 図鑑がどんどん埋まっていくね」", d = "図鑑に25体登録する", kind = "dex", goal = 25, rw = { gem = 300, coin = 8000 } },
			{ n = "たのもしい相棒", s = "リヴァイアサン「その子はもう、立派な守り手ですね」", d = "モンスターを1体 Lv 18 にする", kind = "mlv", goal = 18, rw = { gem = 350 } },
			{ n = "空からの声", s = "リヴァイアサン「霧の主は空の遺跡に何かを残しました。天を目指して」", d = "深海の珊瑚神殿で WAVE 25 まで進む", kind = "dw:AbyssTemple", goal = 25, rw = { egg = "pink", gem = 500, tix = 1 } },
		},
	},
	{
		n = "第4章 天空の審判",
		intro = "雲の上に浮かぶ古代の遺跡。雷鳴とどろく空で、天の守護者があなたの力を見定めようとしている――。",
		q = {
			{ n = "雲の上の遺跡", s = "ルミナ「すごい…空に島が浮いてる！ でも、ここにも霧が…」", d = "雷鳴の天空遺跡で WAVE 5 まで進む", kind = "dw:SkyRuins", goal = 5, rw = { gem = 250 } },
			{ n = "天にとどく力", s = "ルミナ「ここまで来たあなたなら、きっと大丈夫」", d = "プレイヤーを Lv 16 にする", kind = "lv", goal = 16, rw = { gem = 250, coin = 10000 } },
			{ n = "ボス討伐の証", s = "ルミナ「これまで倒したボスの数が、あなたの勇気の証だよ」", d = "ボスを合計10体倒す", kind = "boss", goal = 10, rw = { gem = 300 } },
			{ n = "雷の回廊", s = "???「…ここから先は、資格ある者のみ」", d = "雷鳴の天空遺跡で WAVE 9 まで進む", kind = "dw:SkyRuins", goal = 9, rw = { coin = 10000 } },
			{ n = "天の守護者", s = "セラフィム「霧に染まった者か…いや、違う。その力、試させてもらう！」", d = "雷鳴の天空遺跡のボス（セラフィム・ガーディアン）を倒す", kind = "db:SkyRuins", goal = 1, rw = { egg = "red", gem = 300 } },
			{ n = "輝く星", s = "セラフィム「見事だ。仲間をさらに高めるがよい」", d = "モンスターを1体 ★3 にする（融合）", kind = "rank", goal = 3, rw = { gem = 350 } },
			{ n = "天の試練", s = "セラフィム「天の頂は、まだ先にある」", d = "雷鳴の天空遺跡で WAVE 20 まで進む", kind = "dw:SkyRuins", goal = 20, rw = { gem = 350 } },
			{ n = "空の図鑑", s = "ルミナ「空の子たちもなかまになったね！」", d = "図鑑に35体登録する", kind = "dex", goal = 35, rw = { gem = 350, coin = 10000 } },
			{ n = "天翔ける相棒", s = "セラフィム「その相棒、天を翔けるにふさわしい」", d = "モンスターを1体 Lv 25 にする", kind = "mlv", goal = 25, rw = { gem = 400 } },
			{ n = "審判のとき", s = "セラフィム「霧の主は魔王城にいる。…魔王バハムートを止めてくれ」", d = "雷鳴の天空遺跡で WAVE 30 まで進む", kind = "dw:SkyRuins", goal = 30, rw = { egg = "pink", gem = 600, tix = 2 } },
		},
	},
	{
		n = "第5章 終焉の城",
		intro = "すべての霧が流れこむ黒い城。その玉座では、終焉の魔王が世界の終わりを待っている――。",
		q = {
			{ n = "魔王城の門", s = "ルミナ「…こわい。でも、あなたといっしょなら進める」", d = "終焉の魔王城で WAVE 5 まで進む", kind = "dw:DemonCitadel", goal = 5, rw = { gem = 300 } },
			{ n = "決戦への備え", s = "ルミナ「魔王はとても強い。もっと力をつけよう」", d = "プレイヤーを Lv 20 にする", kind = "lv", goal = 20, rw = { gem = 300, coin = 15000 } },
			{ n = "大軍団", s = "ルミナ「仲間をもっと増やして、決戦にそなえよう！」", d = "たまごを合計20個孵す", kind = "hatch", goal = 20, rw = { gem = 350 } },
			{ n = "闇の回廊", s = "バハムート「…愚かな人間よ。霧こそが世界のあるべき姿だ」", d = "終焉の魔王城で WAVE 9 まで進む", kind = "dw:DemonCitadel", goal = 9, rw = { coin = 15000 } },
			{ n = "終焉の魔王", s = "ルミナ「バハムート！ あなたの霧を、ここで止める！」", d = "終焉の魔王城のボス（終焉の魔王バハムート）を倒す", kind = "db:DemonCitadel", goal = 1, rw = { egg = "pink", gem = 500 } },
			{ n = "五つの地の守り", s = "ルミナ「草原、火山、海、空、そして魔王城。全部の地を守らなきゃ」", d = "5つのダンジョンでボスを倒す", kind = "dun", goal = 5, rw = { gem = 500 } },
			{ n = "消えゆく霧", s = "バハムート「…まだだ。霧は、わたしひとりのものではない…」", d = "終焉の魔王城で WAVE 20 まで進む", kind = "dw:DemonCitadel", goal = 20, rw = { gem = 400 } },
			{ n = "世界の図鑑", s = "ルミナ「世界中の仲間たちが、あなたを待ってるよ」", d = "図鑑に45体登録する", kind = "dex", goal = 45, rw = { gem = 400, coin = 15000 } },
			{ n = "英雄の相棒", s = "ルミナ「あなたの相棒は、もう英雄の仲間だね」", d = "モンスターを1体 Lv 30 にする", kind = "mlv", goal = 30, rw = { gem = 500 } },
			{ n = "つかの間の平和", s = "バハムート「…霧の主は…別にいる…。闇はまた、よみがえる…」", d = "終焉の魔王城で WAVE 30 まで進む", kind = "dw:DemonCitadel", goal = 30, rw = { egg = "rainbow", gem = 1000, tix = 2 } },
		},
	},
	{
		n = "第6章 闇の再臨",
		intro = "平和もつかの間、黒い霧は前よりも濃くなって戻ってきた。守護者たちが再び闇にのまれていく――（ハードの章）。",
		q = {
			{ n = "よみがえる霧", s = "ルミナ「うそ…草原がまた霧に！ しかも前より濃い…！」", d = "始まりの緑風草原（ハード）で WAVE 10 まで進む", kind = "dh:Grassland", goal = 10, rw = { gem = 400 } },
			{ n = "さらなる高みへ", s = "ルミナ「もっと、もっと強くならなきゃ」", d = "プレイヤーを Lv 25 にする", kind = "lv", goal = 25, rw = { gem = 400, coin = 20000 } },
			{ n = "ふたたびの炎", s = "イフリート「ぐ…またこの霧か…！ たのむ、もう一度…！」", d = "灼熱の溶岩洞窟（ハード）で WAVE 10 まで進む", kind = "dh:Volcano", goal = 10, rw = { gem = 450 } },
			{ n = "絆の極み", s = "ルミナ「仲間を重ねて、もっと強い子に！」", d = "モンスターを合計10回融合する", kind = "fuse", goal = 10, rw = { gem = 450 } },
			{ n = "嘆きの海", s = "リヴァイアサン「…わたしを、止めて…」", d = "深海の珊瑚神殿（ハード）で WAVE 10 まで進む", kind = "dh:AbyssTemple", goal = 10, rw = { egg = "pink", gem = 300 } },
			{ n = "光る四つ星", s = "ルミナ「その子、まぶしいくらいに輝いてる！」", d = "モンスターを1体 ★4 にする（融合）", kind = "rank", goal = 4, rw = { gem = 500 } },
			{ n = "闇を払う者", s = "ルミナ「あなたがボスを倒すたびに、霧が少しずつ晴れていく」", d = "ボスを合計30体倒す", kind = "boss", goal = 30, rw = { gem = 500 } },
			{ n = "記録する者", s = "ルミナ「出会った仲間のこと、ぜんぶ覚えておこうね」", d = "図鑑に55体登録する", kind = "dex", goal = 55, rw = { gem = 500, coin = 20000 } },
			{ n = "闇に負けない相棒", s = "ルミナ「この子となら、どんな闇も怖くない！」", d = "モンスターを1体 Lv 35 にする", kind = "mlv", goal = 35, rw = { gem = 600 } },
			{ n = "天を裂く影", s = "セラフィム「霧の主の名は…ノクス。天の向こうで、すべてを見ている」", d = "雷鳴の天空遺跡（ハード）で WAVE 10 まで進む", kind = "dh:SkyRuins", goal = 10, rw = { egg = "rainbow", gem = 1200, tix = 2 } },
		},
	},
	{
		n = "第7章 神話の頂へ",
		intro = "霧の主ノクス――世界を闇でおおおうとする影。守護者たちの想いを背に、あなたは神話の頂へ挑む――。",
		q = {
			{ n = "魔王の願い", s = "バハムート「わたしも霧にあやつられていた…。ノクスを、倒してくれ」", d = "終焉の魔王城（ハード）で WAVE 10 まで進む", kind = "dh:DemonCitadel", goal = 10, rw = { gem = 600 } },
			{ n = "伝説のテイマー", s = "ルミナ「あなたはもう、伝説のテイマーだよ」", d = "プレイヤーを Lv 30 にする", kind = "lv", goal = 30, rw = { gem = 600, coin = 30000 } },
			{ n = "神話の出会い", s = "ルミナ「ウルトラレアの子が仲間になれば、ノクスにも届くかも！」", d = "ウルトラレアのモンスターを図鑑に1体登録する", kind = "ult", goal = 1, rw = { gem = 700 } },
			{ n = "霧の残り火", s = "ルミナ「最初の草原にも、まだ霧が残ってる…最後まで払おう」", d = "始まりの緑風草原（ハード）で WAVE 20 まで進む", kind = "dh:Grassland", goal = 20, rw = { gem = 700 } },
			{ n = "果てなき戦い", s = "ノクス「…ほう。ここまで来るとは」", d = "どこかのダンジョンで WAVE 40 まで進む", kind = "wave", goal = 40, rw = { egg = "pink", gem = 600 } },
			{ n = "五つ星の輝き", s = "ルミナ「最高の輝き…！ この子がいれば負けない！」", d = "モンスターを1体 ★5 にする（融合）", kind = "rank", goal = 5, rw = { gem = 800 } },
			{ n = "すべての命", s = "ルミナ「出会ったすべての命が、あなたを応援してる」", d = "図鑑に70体登録する", kind = "dex", goal = 70, rw = { gem = 800 } },
			{ n = "最強の絆", s = "ルミナ「いっしょに歩いてきた相棒。最後まで、いっしょだよ」", d = "モンスターを1体 Lv 45 にする", kind = "mlv", goal = 45, rw = { gem = 1000 } },
			{ n = "ノクスとの決戦", s = "ノクス「闇こそ永遠…！ 消えよ、テイマー！」", d = "どこかのダンジョンで WAVE 50 まで進む", kind = "wave", goal = 50, rw = { egg = "rainbow", gem = 1500 } },
			{ n = "神話のはじまり", s = "ルミナ「霧が晴れた…！ ありがとう。あなたの物語は、これからも続いていくよ」", d = "モンスターを1体 Lv 50 にする", kind = "mlv", goal = 50, rw = { egg = "rainbow", gem = 3000, tix = 3 } },
		},
	},
}
-- 通し番号の一覧（d.mq はここで何個受け取ったか）。各クエストに章の番号 ch と章の中の番号 i をつける
MQ.LIST = {}
for c, ch in MQ.CH do
	for i, q in ch.q do
		q.ch, q.i = c, i
		table.insert(MQ.LIST, q)
	end
end

-- 今の進み具合
function MQ.prog(d, Monsters, kind: string): number
	local st = d.st or {}
	local k2, arg = string.match(kind, "^(%a+):(%w+)$")
	if k2 == "dw" then
		local b = d.best or {}
		return math.max(b[arg .. "Normal"] or 0, b[arg .. "Hard"] or 0)
	elseif k2 == "dh" then
		return (d.best or {})[arg .. "Hard"] or 0
	elseif k2 == "db" then
		-- ボスを倒した記録がまだない（数え始める前）ときは、最高WAVEが10以上なら1とみなす
		local b = d.best or {}
		return math.max(st["b_" .. arg] or 0, if math.max(b[arg .. "Normal"] or 0, b[arg .. "Hard"] or 0) >= 10 then 1 else 0)
	elseif kind == "party" then
		return #(d.party or {})
	elseif kind == "rank" then
		local r = 0
		for _, m in d.mons or {} do
			r = math.max(r, m.rank or 1)
		end
		return r
	elseif kind == "ult" then
		local n = 0
		for id in d.dex or {} do
			local m = Monsters[id]
			if m and m.r == "Ultra" and not m.boss then
				n += 1
			end
		end
		return n
	elseif kind == "lv" then
		return d.lv or 1
	elseif kind == "wave" then
		local b = 0
		for _, v in d.best or {} do
			if typeof(v) == "number" and v > b then
				b = v
			end
		end
		return b
	elseif kind == "dun" then
		-- best のキーは「ダンジョン＋難易度」。ダンジョンごとに数える
		local seen, n = {}, 0
		for k, v in d.best or {} do
			if typeof(v) == "number" and v >= 10 then
				local id = string.gsub(tostring(k), "Normal$", "")
				id = string.gsub(id, "Hard$", "")
				if not seen[id] and id ~= "Xmas" then
					seen[id], n = true, n + 1
				end
			end
		end
		return n
	elseif kind == "dex" then
		local n = 0
		for id in d.dex or {} do
			local m = Monsters[id]
			if m and not m.boss and not m.foe then
				n += 1
			end
		end
		return n
	elseif kind == "mlv" then
		local b = 0
		for _, m in d.mons or {} do
			b = math.max(b, m.lv or 1)
		end
		return b
	end
	return st[kind] or 0
end

-- 今のクエスト（全部終わったら nil）と、達成しているか
function MQ.cur(d, Monsters)
	local q = MQ.LIST[(d.mq or 0) + 1]
	if not q then
		return nil, 0, false
	end
	local p = MQ.prog(d, Monsters, q.kind)
	return q, p, p >= q.goal
end

-- 報酬の表示（「ダイヤ500・金のたまご」など）
MQ.EGGN = { white = "白のたまご", silver = "銀のたまご", gold = "金のたまご", red = "赤のたまご", pink = "ピンクのたまご", rainbow = "虹のたまご" }
function MQ.rwText(rw): string
	local t = {}
	if rw.gem then
		table.insert(t, "ダイヤ" .. rw.gem)
	end
	if rw.egg then
		table.insert(t, MQ.EGGN[rw.egg] or rw.egg)
	end
	if rw.tix then
		table.insert(t, "ガチャチケット×" .. rw.tix)
	end
	if rw.coin then
		table.insert(t, rw.coin .. "コイン")
	end
	return table.concat(t, "・")
end

-- モンスターのレベル：最大50。次のレベルまでの経験値
MQ.MON_MAX = 50
function MQ.monNext(lv: number): number
	return math.floor(20 * lv ^ 1.5)
end

return MQ
