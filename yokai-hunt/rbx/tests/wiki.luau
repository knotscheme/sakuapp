-- 攻略wikiの表を、ゲームの数字から書き出す: cd rbx && lune run tests/wiki.luau → ../wiki/*.txt（wikiwiki.jp の書き方）
-- 公開済みの章（LAST）までの物だけを載せる。先の章・開発者だけの得物・合言葉は載せない
local fs, lu = require("@lune/fs"), require("@lune/luau")
local LAST = 7
local IMG = "&attachref(,button){画像を入れる};" -- 貼った後、ボタンから wiki/img の絵を入れる。置き場のURLは書かない（先の章の構成まで読めてしまう）
local function load(n: string): any
	local s = fs.readFile("src/shared/" .. n .. ".luau")
	if n == "Config" and LAST >= 7 then s = string.gsub(s, "C%.ch7 = false", "C.ch7 = true") end
	return lu.load(s, { debugName = n, environment = { require = function(x) return load(x) end, script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) } } :: any })()
end
local F, B, Y, C = load("Forge"), load("Buff"), load("Yokai"), load("Config")
local FOES = { { "katashiro", "gaki", "karakasa", "kamaitachi", "oni" }, { "mokugyo", "karasu", "datara", "tengu" }, { "kappa", "dorotabo", "gama", "ushioni" }, { "momen", "ningyo", "tsuchigumo", "jorogumo" }, { "chochin", "shamisen", "oboro", "honeonna" }, { "nunobito", "teshoji", "yanushi", "gashadokuro" }, { "funayurei", "bakegani", "isonade", "umibozu" } }
local CH = { "第一章　約束", "第二章　異議なし", "第三章　二人分の膳", "第四章　糸の家", "第五章　知らぬが花", "第六章　裏ノ里", "第七章　覚えていた村" }
local BAR = { "第一章　約束", "第二章　異議なし", "第三章　二人分の膳" }
local ok: { [string]: boolean }, from = {}, {} :: { [string]: { string } }
local function foe(id: string) for k, n in F.drops[id] do ok[k] = true; from[k] = from[k] or {}; table.insert(from[k], Y.list[id].name .. "×" .. n) end end
for i = 1, LAST do for _, id in FOES[i] do foe(id) end end
foe("shishi")
local function cost(c: any): string?
	local l = {}
	for _, k in F.itemOrder do if c[k] then if not ok[k] then return nil end table.insert(l, F.items[k].name .. "×" .. c[k]) end end
	return table.concat(l, "、")
end
local function put(n: string, s: string) fs.writeFile("../wiki/" .. n .. ".txt", s .. "\n"); print(n, #s) end

local o = { "*刀一覧", IMG, "#contents", "数字は「無銘」を100とした目安です。+1鍛えるごとに攻撃が5上がり、+5まで鍛えられます。", "**能力", "|64|44|44|44|44||c", "|~刀|~攻撃|~崩し|~気|~速さ|~特徴|h" }
local OU = { mumei = "影とともに斬り重ね、最後に巨きな影が斬り下ろす。", shiranagashi = "形代が次々に斬り込み、巨きな形代が降りてくる。", uemura = "餓鬼が一斉に喰らいつき、巨きな餓鬼が跳びかかる。", honeshigure = "唐傘が舞い、骨の雨が降りそそぐ。", tsujikaze = "三匹の鎌鼬が駆け抜け、巨きな鎌鼬が斬り裂く。", yakusoku = "赤鬼が立ち上がり、金棒を振り下ろす。", nureba = "烏の群れが舞い、巨きな烏天狗が急降下する。", yamaoroshi = "嵐が渦を巻き、大天狗が空から降ってくる。", mizukagami = "水の影が斬り込み、巨きな蝦蟇がのしかかる。", yonaki = "蜘蛛の糸が張りめぐらされ、牛鬼が跳びかかる。", hataori = "赤い糸が張りつめ、女郎蜘蛛が覆いかぶさる。", yatsuka = "土蜘蛛が跳ね上がり、上からのしかかる。", hyoka = "氷の椿が咲き、骨女が薙ぎ払う。", wadachi = "火の車輪が巡り、朧車が轢いて駆け抜ける。", shirasawari = "四方の障子が閉まり、手の影が増えていく。", muen = "がしゃどくろが、上から手で叩き潰す。", kaeribi = "夜の海から海坊主が立ち上がり、両の腕で叩き伏せる。", yuibi = "灯籠が夜空へ昇り、一度に降りそそぐ。", kyubi = "大狐が跳びかかり、噛みつく。", guren = "燃える腕が地を割って伸び、叩き潰す。", hatsuhi = "陽が昇り、大獅子が現れて吠える。" } -- 奥義の動く絵：tools/ougi_dump.py → ougi_mov.py
local og = { "*奥義一覧", "#contents", "刀ごとに、奥義が違います。敵を斬って気が満ちると放てます。", "相手は、鍛冶場の試し斬りの藁人形です。能力と作り方は[[刀一覧]]にあります。", "技の中身が見えるように、六割の速さで流しています（九つ火は別に作った映像で、速さは元のまま）。" }
local one = { "**一本ずつ", "奥義を放つと、自分と仲間全員に30秒間の効果がつきます。" } -- 絵は tools/wiki_img2.py の sw_*.jpg
for _, id in F.swordOrder do
	local s = F.swords[id]
	local c = cost(s.cost)
	if c and ok[s.main] and id ~= "pc" then
		table.insert(o, `|{s.name}|{s.atk}|{s.post}|{s.gain}|{s.speed}|{s.trait}|`)
		local b = {}
		for _, k in B.blade[id] do table.insert(b, B.of[k].name .. "（" .. B.of[k].short .. "）") end
		for _, l in { `***{s.name}`, `&attachref(sw_{id}.jpg);`, s.trait .. "。", `|~入手方法|{s.how or (c == "" and "最初から持っている") or c}|`, `|~鍛える素材|{F.items[s.main].name}＋玉鋼|`, `|~奥義|[[{C.ougi.of[id].name}>奥義一覧]]|`, `|~無双|{C.musou.of[id].name}|`, `|~30秒間の効果|{table.concat(b, "&br;")}|` } do table.insert(one, l) end
		for _, l in { `**{s.name}「{C.ougi.of[id].name}」`, `&attachref(sw_{id}.jpg);`, id == "kyubi" and "&attachref(mv_kyubi.webp);" or `&attachref(mv_ogs_{id}.webp);`, assert(OU[id]) } do table.insert(og, l) end
	end
end
local up, m, t = { "**鍛えるのに要る数", "|~段|~専用の素材|~玉鋼|h" }, 0, 0
for lv = 0, F.top - 1 do local q = F.up("mumei", lv); m += q.kami; t += q.tama; table.insert(up, `|+{lv}→+{lv + 1}|{q.kami}|{q.tama}|`) end
table.insert(up, `|合計|{m}|{t}|`)
put("奥義一覧", table.concat(og, "\n"))
put("刀一覧", table.concat(o, "\n") .. "\n" .. table.concat(up, "\n") .. "\n" .. table.concat(one, "\n"))

local i = { "*素材一覧", "数は、難しさ「並」で一体を倒した時の個数です。「鬼」は約1.5倍、「地獄」は2倍になります。", "|~素材|~落とす妖怪|~使い道（刀）|~使い道（お守り）|h" }
for _, k in F.itemOrder do if ok[k] then
	local a, b = {}, {}
	for _, id in F.swordOrder do local s = F.swords[id]; if s.cost[k] and cost(s.cost) then table.insert(a, s.name) end end
	for _, id in F.charmOrder do local s = F.charms[id]; if s.cost[k] and cost(s.cost) then table.insert(b, s.name) end end
	if k == "tama" then a, b = { "ほぼすべて" }, { "多くのお守り" } end
	if #a == 0 and from[k][1] and string.find(from[k][1], "大獅子") then a = { "「初春の獅子」と「初日」の交換" } end
	table.insert(i, `|{F.items[k].name}|{table.concat(from[k], "、")}|{table.concat(a, "、")}|{table.concat(b, "、")}|`)
end end
put("素材一覧", table.concat(i, "\n"))

local c = { "*お守り一覧", "鍛冶屋で作れます。身に着けられるのは一つです。", "|~お守り|~効果|~素材|h" }
for _, id in F.charmOrder do local s = F.charms[id]; local q = cost(s.cost); if q then table.insert(c, `|{s.name}|{s.trait}|{q}|`) end end
put("お守り一覧", table.concat(c, "\n"))

local y = { "*妖怪一覧", IMG, "#contents", "画像の大きさの比は、実際とは違います。" }
for n = 1, LAST do
	table.insert(y, "**" .. (BAR[n] or CH[n])); table.insert(y, "|~妖怪|~倒し方のこつ|~落とす素材|h")
	for _, id in FOES[n] do local l = {}; for _, k in F.itemOrder do if F.drops[id][k] then table.insert(l, F.items[k].name .. "×" .. F.drops[id][k]) end end
		table.insert(y, `|{Y.list[id].name}（{Y.list[id].yomi}）|{string.gsub(Y.list[id].hint, "\n", "")}|{table.concat(l, "&br;")}|`) end
end
put("妖怪一覧", table.concat(y, "\n"))

-- 物語の人物と、道で拾う紙（ネタバレを含む）
local T, L = load("Tale"), load("Letters")
local NUM = { "一", "二", "三", "四", "五", "六", "七", "八", "九", "十" }
local p = { "*登場人物", "#contents", "''各章の結末に触れています。''章を終えるごとに分かる事を、順に並べています。" }
local FACE = { ["名無し"] = "nanashi", ["燈"] = "tomori", ["六郎太"] = "rokurota", ["ハツ"] = "hatsu", ["弥助"] = "yasuke", ["円慶"] = "enkei", ["了念"] = "ryonen", ["おたき"] = "otaki", ["小夜"] = "sayo", ["お絹"] = "okinu", ["糸乃"] = "itono", ["志乃"] = "shino", ["番頭"] = "banto", ["綴"] = "tsuzuri", ["灯りを持つ手"] = "kage", ["面の剣士"] = "kage", ["灘吉"] = "nadakichi", ["波江"] = "namie" } -- 絵は tools/wiki_img2.py
for _, q in T.folk do
	local l = {}
	for _, r in q.of do if r[1] <= LAST then table.insert(l, `|{r[1] == 0 and "はじめ" or "第" .. NUM[r[1]] .. "章の後"}|{string.gsub(r[2], "\n", "")}|`) end end
	if #l > 0 then table.insert(p, "**" .. q.name .. "（" .. q.role .. "）"); if FACE[q.name] then table.insert(p, `&attachref(p_{FACE[q.name]}.jpg);`) end; for _, r in l do table.insert(p, r) end end
end
for _, q in { { "chiyo", "千代（薬師）", "傷を気にかけ、名無しの薬も包んでいる。" }, { "ibuki", "伊吹（狩り仲間）", "弓使い。軽口が多いが、名無しをよく見ている。" }, { "sumi", "澄（門番）", "門の提灯を、毎晩数えて灯す。数えると、いつも三十一ある。" }, { "kotaro", "小太郎（里の子ども）", "大人が言わないことを、そのまま口にする。" }, { "gensai", "玄斎（寄合の長老）", "里の古い話を、掘り返すなと言う。" }, { "zenimaru", "銭丸（行商人）", "鼻が利く。狸の話になると、話をそらす。" } } do
	table.insert(p, `**{q[2]}\n&attachref(p_{q[1]}.jpg);\n|はじめ|{q[3]}|`)
end
put("登場人物", table.concat(p, "\n"))
local g = { "*手紙一覧", "#contents", "道で拾う紙と、残された字です。''謎解きの手がかりを含みます。''" }
for n = 1, LAST do
	table.insert(g, "**" .. CH[n]); table.insert(g, "|~名前|~場所|~書かれていた言葉|~名無しの見立て|h")
	for _, k in L.order do local q = L.list[k]; if q.ch == n then table.insert(g, `|{q.name}|{q.at}|{string.gsub(q.a, "\n", "&br;")}|{string.gsub(string.gsub(q.b, "\n\n", "&br;"), "\n", "")}|`) end end
end
put("手紙一覧", table.concat(g, "\n"))
