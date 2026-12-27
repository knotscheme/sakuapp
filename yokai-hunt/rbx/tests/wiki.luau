-- 攻略wikiの表を、ゲームの数字から書き出す: cd rbx && lune run tests/wiki.luau → ../wiki/*.txt（wikiwiki.jp の書き方）
-- 公開済みの章（LAST）までの物だけを載せる。先の章・開発者だけの得物・合言葉は載せない
local fs, lu = require("@lune/fs"), require("@lune/luau")
local LAST = 5
local IMG = "&attachref(,button){画像を入れる};" -- 貼った後、ボタンから wiki/img の絵を入れる。置き場のURLは書かない（先の章の構成まで読めてしまう）
local function load(n: string): any
	local s = fs.readFile("src/shared/" .. n .. ".luau")
	return lu.load(s, { debugName = n, environment = { require = function(x) return load(x) end, script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) } } :: any })()
end
local F, B, Y, C = load("Forge"), load("Buff"), load("Yokai"), load("Config")
local FOES = { { "katashiro", "gaki", "karakasa", "kamaitachi", "oni" }, { "mokugyo", "karasu", "datara", "tengu" }, { "kappa", "dorotabo", "gama", "ushioni" }, { "momen", "ningyo", "tsuchigumo", "jorogumo" }, { "chochin", "shamisen", "oboro", "honeonna" }, { "nunobito", "teshoji", "yanushi", "gashadokuro" } }
local CH = { "第一章　約束", "第二章　異議なし", "第三章　二人分の膳", "第四章　糸の家", "第五章　知らぬが花" }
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
local how, art = { "**入手方法", "|64|||c", "|~刀|~入手方法・必要な素材|~鍛える時の素材|h" }, { "**奥義と無双", "奥義を放つと、自分と仲間全員に30秒間の効果がつきます。", "|64|72|72||c", "|~刀|~奥義|~無双|~30秒間の効果|h" }
for _, id in F.swordOrder do
	local s = F.swords[id]
	local c = cost(s.cost)
	if c and ok[s.main] and id ~= "pc" then
		table.insert(o, `|{s.name}|{s.atk}|{s.post}|{s.gain}|{s.speed}|{s.trait}|`)
		table.insert(how, `|{s.name}|{s.how or (c == "" and "最初から持っている") or c}|{F.items[s.main].name}＋玉鋼|`)
		local b = {}
		for _, k in B.blade[id] do table.insert(b, B.of[k].name .. "（" .. B.of[k].short .. "）") end
		table.insert(art, `|{s.name}|{C.ougi.of[id].name}|{C.musou.of[id].name}|{table.concat(b, "&br;")}|`)
	end
end
local up, m, t = { "**鍛えるのに要る数", "|~段|~専用の素材|~玉鋼|h" }, 0, 0
for lv = 0, F.top - 1 do local q = F.up("mumei", lv); m += q.kami; t += q.tama; table.insert(up, `|+{lv}→+{lv + 1}|{q.kami}|{q.tama}|`) end
table.insert(up, `|合計|{m}|{t}|`)
put("刀一覧", table.concat(o, "\n") .. "\n" .. table.concat(how, "\n") .. "\n" .. table.concat(up, "\n") .. "\n" .. table.concat(art, "\n"))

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
