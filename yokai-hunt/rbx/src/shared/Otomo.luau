--!strict
-- お供：人は忘れた。でも、そばにいたものは覚えていた。章を終えて里へ帰ると、待っている
local Ido = require(script.Parent.Ido)
local O = {}
O.order = { "mamedanuki", "nekomata" } -- 提灯の子（九章）とシロ（十二章）は、その章で
-- spot: 待っている所と、向き先（m）／ rest: 連れていない間、空き家の前で座る所 ／ who: 井戸の品の持ち主の番号
-- heal: 傷を負うと、握り飯で癒やす（残りの割合, 癒える量, 一品ごとに増える分, 次までの秒）
-- leap: 斬り合いの中で、飛びかかる（傷, 一品ごとに増える分, 次までの秒, 届くまでの秒）
O.of = {
	mamedanuki = { name = "豆狸", where = "門のそば", ch = 1, who = 1, tall = 0.95, spot = { 1.5, -20.6, 0, -16 }, rest = { -4.75, 4.35, 0, 3.9 }, bond = "弥助に、握り飯を分けてもらっていた。\n森の入口で、ずっと、帰りを待っていた。",
		skill = "傷が深くなると、握り飯を差し出す", heal = { 0.45, 18, 3, 60 } },
	nekomata = { name = "猫又", where = "鍛冶場のそば", ch = 3, who = 2, tall = 0.75, spot = { -7.95, -4.78, -7.3, -6.4 }, rest = { -4.75, 1.85, 0, 1.6 }, bond = "小夜の飯の時間を、覚えている。\n二人目の茶わんを、毎晩、空にしていた。",
		skill = "斬り合いの中へ、飛びかかる", leap = { 24, 4, 7, 0.42 } },
} :: { [string]: any }
-- 足あと探し：三つの跡を順にたどり（1〜3）、茶屋のハツに飯を頼む（4）。それを持って待っている所へ行くと、仲間になる
-- at: 跡のある所（m） ／ say: 調べた時の言葉 ／ ask: ハツの言葉 ／ food: もらう物
O.steps = 4
O.trail = {
	mamedanuki = { food = "握り飯", at = { { 2.6, 2.6 }, { -1.6, 9.0 }, { -1.4, -9.5 } }, say = {
		{ "土の上に、小さな足あと。", "森の方から来て、里の中を、歩き回っている。" },
		{ "足あとが、井戸のそばで、止まっている。", "水を飲んだらしい。……竹皮の切れ端が、落ちている。" },
		{ "足あとは、門の方へ、続いている。", "一歩が、とても小さい。腹を、空かせているようだ。" },
	}, ask = { "ハツ「握り飯かい？　ちょうど一つ、余ってるよ」", "ハツ「……あの、小さいのに、やるんだろう。持っておいき」" } },
	nekomata = { food = "茶わんの飯", at = { { 1.5, 16 }, { 3.0, -8.5 }, { -3.6, -3.2 } }, say = {
		{ "土の上に、丸い足あと。爪の跡は、無い。", "尾を引いた跡が、二本、並んでいる。" },
		{ "丸くなって、眠った跡がある。", "まだ、少しだけ、あたたかい。" },
		{ "足あとは、鍛冶場の方へ、続いている。", "……飯の時間を、待っているのだろう。" },
	}, ask = { "ハツ「飯を一つ？　あんた、もう食べたろうに」", "ハツ「……誰かの分なんだね。よそっておくよ」" } },
} :: { [string]: any }
function O.step(s: any, id: string): number return tonumber(string.match(typeof(s) == "string" and s or "", id .. ":(%d)")) or 0 end
-- 思い出の品を渡すと出る、昔の短い場面
O.memory = {
	nigiri = { "竹皮を開くと、握り飯が、二つ。", "大きな手が、一つを、こちらへ押した。", "「森の衆にも、腹の減る日はあるべ」" },
	koma = { "切り株の上で、独楽が回る。", "豆狸は、止まるまで、息を詰めて見ていた。", "「もう一回か。……よし、もう一回だ」" },
	netsuke = { "手斧の根付に、小さな歯の跡。", "叱る声は、しなかった。", "かわりに、頭の上に、手が、一つ乗った。" },
	matsu = { "松ぼっくりを、糸でつないだ、首飾り。", "「これで、おめえも、うちの者だ」", "その日から、森の入口で、待つようになった。" },
	suzu = { "ちりん、と鳴ると、飯の時間だった。", "小さな足音が、縁の下まで、迎えに来た。", "「ここだよ。……ないしょだよ」" },
	temari = { "手鞠が、縁側を転がっていく。", "追いかけて、つかまえて、また、返した。", "笑い声が、日の暮れるまで、続いた。" },
	chawan = { "一人分の茶わんから、もう一つの茶わんへ。", "半分にした飯の、湯気が、二つ。", "「わたし、もう、おなかいっぱい」" },
	niboshi = { "棚の上の袋を、二人で、見上げている。", "「おとうには、言わないでね」", "槌の音が、一度だけ、笑うように、外れた。" },
} :: { [string]: { string } }
function O.split(s: any): { [string]: boolean } local t = {}; for _, k in string.split(typeof(s) == "string" and s or "", ",") do if k ~= "" then t[k] = true end end; return t end
function O.gifts(id: string): { any } local l = {}; for _, q in Ido.list do if q.who == O.of[id].who then table.insert(l, q) end end; return l end
function O.owner(item: string): string? local q = (Ido.of :: any)[item]; if q then for k, o in O.of do if o.who == q.who then return k end end end; return nil end
-- なつき：渡した品の数
function O.bond(id: string, gave: any): number local t, n = O.split(gave), 0; for _, q in O.gifts(id) do if t[q.id] then n += 1 end end; return n end
return O
