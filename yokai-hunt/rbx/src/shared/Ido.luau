--!strict
-- 里の井戸：一日に一度、ただで汲める。上がるのは、お供になる者たちの「思い出の品」。同じ物は二度上がらない
-- 十五そろった後は、玉鋼が上がる。日の変わり目は、日本の夜中の零時
local I = {}
I.at = { -3.9, 7.6 } -- 井戸の立つ所（m）
I.reach = 4
-- ch: この章を終えると、誰の物か分かる
I.who = { { name = "豆狸", ch = 1 }, { name = "猫又", ch = 3 }, { name = "提灯の子", ch = 9 }, { name = "シロ", ch = 12 } }
-- 並びは、絵（ui/items8.png、横5・縦3）と同じ。who: 上の表の番号
I.list = {
	{ id = "nigiri", who = 1, name = "竹皮の握り飯", text = "二つ包んで、一つは、\nいつも誰かに分けていた。" },
	{ id = "koma", who = 1, name = "木の独楽", text = "軸が、少し曲がっている。\n誰かを待つ間に、削ったのだろう。" },
	{ id = "netsuke", who = 1, name = "手斧の根付", text = "柄の所に、小さな歯の跡。\n人の歯では、ない。" },
	{ id = "matsu", who = 1, name = "松ぼっくりの首飾り", text = "人の首に掛けるには、\n輪が、小さすぎる。" },
	{ id = "suzu", who = 2, name = "朱い紐の鈴", text = "鳴らすと、どこかで皿を置く音がする。\n飯の時間の、合図だった。" },
	{ id = "temari", who = 2, name = "色糸の手鞠", text = "糸が、爪で引かれている。\n遊び相手は、人では、なかったらしい。" },
	{ id = "chawan", who = 2, name = "欠けた小さな茶碗", text = "二人目の飯を、よそう椀。\n朝には、きれいに空になっていた。" },
	{ id = "niboshi", who = 2, name = "煮干しの袋", text = "紐が、何度も噛み切られ、\n何度も、結び直してある。" },
	{ id = "chochin", who = 3, name = "破れた小さな提灯", text = "家の印が、あったはずの所だけ、\n紙が、破れて無い。" },
	{ id = "rosoku", who = 3, name = "燃え残りの蝋燭", text = "帰りを待つ間だけ、灯す決まり。\n残りは、あと少し。" },
	{ id = "kagi", who = 3, name = "錆びた家の鍵", text = "木札に、字は無い。\n手に乗せると、指が、形を覚えていた。" },
	{ id = "eda", who = 4, name = "噛み跡のある棒", text = "投げた物は、必ず戻ってきた。\n戻らなかったのは、投げた人の方だ。" },
	{ id = "kubimaki", who = 4, name = "藍の首巻き", text = "繕った跡が、いくつもある。\n人の匂いは、もう、しない。" },
	{ id = "zori", who = 4, name = "片方の草履", text = "もう片方は、庭に埋めてある。\n叱った覚えが、ある気がする。" },
	{ id = "mizuzara", who = 4, name = "素焼きの水皿", text = "空になるたび、誰かが、水を足していた。\n今も、少し、濡れている。" },
}
I.of = {} :: { [string]: any }
for i, q in I.list do I.of[q.id] = q; (q :: any).i = i end
function I.day(now: number): number return (now + 9 * 3600) // 86400 end
function I.left(now: number): number return 86400 - (now + 9 * 3600) % 86400 end -- 次に汲めるまでの秒
-- 何が上がるか。have: もう持っている品。まだの物の中から、章の進みに近い物を出やすくする
function I.pick(rng: Random, have: { [string]: boolean }, done: number): string?
	local l, sum = {}, 0
	for _, q in I.list do
		if have[q.id] then continue end
		local w = I.who[q.who].ch <= done + 1 and 3 or 1
		sum += w
		table.insert(l, { q.id, w })
	end
	if #l == 0 then return nil end
	local r = rng:NextNumber() * sum
	for _, q in l do r -= q[2] :: number; if r <= 0 then return q[1] :: string end end
	return l[#l][1] :: string
end
I.more = 5 -- そろった後の玉鋼
function I.pic(id: string): (number, number) local i = I.of[id].i - 1; return i % 5 * 192, i // 5 * 192 end
return I
