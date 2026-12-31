--!strict
-- 日替わりの依頼板：里の者が書いた頼みが、毎日三枚。小さい妖怪・大きい妖怪・腕前。三つとも納めると、もう一つ礼がある
local Forge, Ido, C = require(script.Parent.Forge) :: any, require(script.Parent.Ido) :: any, require(script.Parent.Config) :: any
local I = {}
I.reach = 6 -- 板の前（m）
I.bonus = { tama = 5, zeni = C.zeni and 80 or nil, maga = C.maga and 1 or nil } -- 三つとも納めた礼
-- ch: その章を遊べる人にだけ出る ／ n: 一度の狩りで足りる数
I.small = {
	{ k = "katashiro", ch = 1, n = 6, who = "千代", text = "白い紙が、川を上って来るの。\n……薬草を、摘みに行けない。" },
	{ k = "gaki", ch = 1, n = 6, who = "ハツ", text = "団子の粉に、爪の跡。\n分けてやる分も、もう無いよ。" },
	{ k = "karakasa", ch = 1, n = 4, who = "銭丸", text = "竹の道で、傘が跳ねてて、\n荷が、通れねえんでさ。" },
	{ k = "mokugyo", ch = 2, n = 6, who = "玄斎", text = "夜ごと、山で木魚が鳴る。\n数が、合わぬ。……静めよ。" },
	{ k = "karasu", ch = 2, n = 3, who = "伊吹", text = "矢を、端から持って行かれる。\n空の上で、笑ってやがるんだ。" },
	{ k = "kappa", ch = 3, n = 3, who = "小太郎", text = "沼で、だれかが呼ぶんだって。\nぼく、まだ泳げないのに。" },
	{ k = "dorotabo", ch = 3, n = 5, who = "ハツ", text = "田の土が、立って歩くとさ。\n苗を、植えられないよ。" },
	{ k = "momen", ch = 4, n = 3, who = "千代", text = "包帯にと、干した布が、\n一枚、戻って来ないの。" },
	{ k = "ningyo", ch = 4, n = 3, who = "綴", text = "糸の音を、書き留めたい。\nまず、切って来てください。" },
	{ k = "chochin", ch = 5, n = 3, who = "澄", text = "門の灯に、よその灯が混じる。\n見分けが、付かなくなる前に。" },
	{ k = "shamisen", ch = 5, n = 4, who = "銭丸", text = "弦の音で、客が皆、そっちへ。\n商売あがったりだ。" },
	{ k = "nunobito", ch = 6, n = 6, who = "伊吹", text = "影が、こっちの真似をする。\n矢じゃ、らちが明かねえ。" },
	{ k = "teshoji", ch = 6, n = 3, who = "六郎太", text = "戸の向こうで、手が鳴る。\n……建て付けじゃ、ない。" },
} :: { any }
I.big = {
	{ k = "kamaitachi", ch = 1, n = 1, who = "伊吹", text = "風に、弓の弦を切られた。\nかたきを、頼む。" },
	{ k = "oni", ch = 1, n = 1, who = "燈", text = "霧の奥で、まだ声がするの。\nもう一度、送ってあげて。" },
	{ k = "datara", ch = 2, n = 1, who = "六郎太", text = "山で、鎚の音がする。\n休ませてやれ。……同業だ。" },
	{ k = "tengu", ch = 2, n = 1, who = "玄斎", text = "鐘なし山が、また騒ぐ。\n……聞かぬふりも、疲れた。" },
	{ k = "gama", ch = 3, n = 1, who = "銭丸", text = "渡し舟が、丸ごと呑まれた。\n荷はいい。舟を、頼みます。" },
	{ k = "ushioni", ch = 3, n = 1, who = "六郎太", text = "沼の水が、また上がった。\n……行ってくれるか。" },
	{ k = "tsuchigumo", ch = 4, n = 1, who = "綴", text = "蔵の床下が、空洞です。\n記録には、何もありません。" },
	{ k = "jorogumo", ch = 4, n = 1, who = "千代", text = "眠ると、糸の夢を見る人が、\n三人。……お願い。" },
	{ k = "oboro", ch = 5, n = 1, who = "澄", text = "夜中、車の音が門を過ぎる。\nわだちが、残らない。" },
	{ k = "honeonna", ch = 5, n = 1, who = "ハツ", text = "雪の匂いのするお客が、\n誰かを、待っているんだよ。" },
	{ k = "yanushi", ch = 6, n = 1, who = "伊吹", text = "家が、歩いた。飲んでねえぞ。\n見て来てくれ。" },
	{ k = "gashadokuro", ch = 6, n = 1, who = "燈", text = "名の無い人たちの足音が、\nまた、里へ向かっているの。" },
} :: { any }
I.skill = {
	{ k = "#parry", ch = 1, n = 5, who = "澄", title = "見切りを決める", text = "受けて、流す。\n守る剣を、忘れるな。" },
	{ k = "#clean", ch = 1, n = 1, who = "千代", title = "倒れずに祓う", text = "大物の前で、倒れないでね。\n……それだけで、いいの。" },
	{ k = "#ougi", ch = 1, n = 2, who = "小太郎", title = "奥義を放つ", text = "どかーん、ってやつ、見たい！\nあした、話を聞かせてね。" },
} :: { any }
-- その日の三枚。ch: その朝までに終えた章の数（日の途中で章を終えても、貼り替わらない）
-- 章を先に決める：大きい妖怪の章は一日に一つずつ進み、小さい妖怪は別の章から。だから続けて同じ物は来ない
function I.list(day: number, ch: number): { any }
	local top = math.clamp(ch, 1, 6)
	local function pick(l: { any }, c: number): any
		local t = {}
		for _, q in l do if q.ch == c then table.insert(t, q) end end
		return t[day // top % #t + 1]
	end
	local c = day % top
	return { pick(I.small, (c + top // 2) % top + 1), pick(I.big, c + 1), I.skill[day % #I.skill + 1] }
end
function I.title(q: any, names: any): string return q.title or names[q.k].name .. "を祓う" end
-- 礼：祓った妖怪の素材と、玉鋼
function I.gift(q: any): { [string]: number }
	if string.sub(q.k, 1, 1) == "#" then return { tama = 4, zeni = C.zeni and 40 or nil } end
	local t, small = {}, table.find(I.small, q) ~= nil
	for k, v in Forge.drops[q.k] do if k ~= "tama" then t[k] = small and v * 2 or v end end
	t.tama = small and 2 or 3
	t.zeni = C.zeni and 40 or nil -- 銭
	return t
end
-- 属性 Irai「日|章|1枚目の数,2枚目,3枚目|受け取った番号」を読む。今日の分でなければ nil
function I.read(s: any, now: number): any
	local d, c, v, g = string.match(typeof(s) == "string" and s or "", "^(%d+)|(%d+)|([%d,]*)|(%d*)$")
	if not d or tonumber(d) ~= Ido.day(now) then return nil end
	local n, l = {}, I.list(tonumber(d) :: number, tonumber(c) :: number)
	for x in string.gmatch(v :: string, "%d+") do table.insert(n, tonumber(x) :: number) end
	local o, all = {}, true
	for i, q in l do
		o[i] = { q = q, v = math.min(n[i] or 0, q.n), done = (n[i] or 0) >= q.n, got = string.find(g :: string, tostring(i), 1, true) ~= nil }
		all = all and o[i].got
	end
	return { list = o, all = all, bonus = string.find(g :: string, "4", 1, true) ~= nil }
end
-- 受け取れる礼があるか
function I.due(s: any, now: number): boolean
	local r = I.read(s, now)
	if not r then return false end
	for _, o in r.list do if o.done and not o.got then return true end end
	return r.all and not r.bonus
end
return I
